{ ... }:

{
  # Postiz, the social media scheduler, at https://postiz.smallv.fyi through
  # the Cloudflare Tunnel (elsewhere-tunnel.nix). It has to be public: the
  # platforms' OAuth apps only accept public HTTPS callback URLs, and some
  # (Instagram, TikTok) fetch the media to publish from Postiz's own URL.
  #
  # Postiz is not in nixpkgs, so it runs from the upstream images on a podman
  # network, after gitroomhq/postiz-docker-compose, except that one Postgres
  # holds both the Postiz and the Temporal databases. Temporal's visibility
  # store must stay in Elasticsearch: in Postgres it allows only 3 Text
  # search attributes, and Postiz registers more, so its backend won't start.
  #
  # Registration closes after the first account (DISABLE_REGISTRATION), so
  # sign up once right after deploying. Social platform keys (YOUTUBE_*,
  # TIKTOK_*, ...) go in the postiz-env secret as they are set up.
  #
  # Cloudflare caps an upload at 100 MB. At home and on the tailnet, Caddy
  # serves the same name directly (caddy.nix), with no limit.
  #
  #   /var/lib/postiz/postgres  Postgres data
  #   /var/lib/postiz/redis     Redis data
  #   /var/lib/postiz/uploads   media uploaded to Postiz
  #   /var/lib/postiz/config    Postiz's /config
  flake.nixosModules.postiz =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      host = "postiz.smallv.fyi";
      port = 4007;
      network = "postiz";
      root = "/var/lib/postiz";

      secret = name: {
        sopsFile = ../../secrets/postiz.yaml;
        key = name;
      };

      # Upstream's development-sql.yaml, less its dev-only cache setting.
      dynamicConfig = pkgs.writeText "temporal-dynamicconfig.yaml" ''
        limit.maxIDLength:
          - value: 255
            constraints: {}
      '';
    in
    {
      sops.secrets = {
        # POSTGRES_PASSWORD=...
        "postiz-postgres-env" = secret "postgres-env";
        # POSTGRES_PWD=..., the same password, for Temporal.
        "postiz-temporal-env" = secret "temporal-env";
        # JWT_SECRET, ENCRYPTION_KEY and DATABASE_URL (with the password).
        # Platform keys are added here too; Postiz restarts to read them.
        "postiz-env" = secret "postiz-env" // {
          restartUnits = [ "podman-postiz.service" ];
        };
      };

      systemd.tmpfiles.settings."10-postiz" =
        lib.genAttrs
          [
            root
            "${root}/postgres"
            "${root}/redis"
            "${root}/config"
          ]
          (_: {
            d.mode = "0700";
          })
        // {
          # The container's nginx serves /uploads as an unprivileged user, so
          # it must be able to read it; the host's users are still kept out
          # by ${root}, which stays 0700.
          "${root}/uploads".d.mode = "0755";
        };

      virtualisation.oci-containers.containers = {
        postiz-postgres = {
          image = "docker.io/library/postgres:16-alpine";
          networks = [ network ];
          environment = {
            POSTGRES_USER = "postiz";
            POSTGRES_DB = "postiz";
          };
          environmentFiles = [ config.sops.secrets."postiz-postgres-env".path ];
          volumes = [ "${root}/postgres:/var/lib/postgresql/data" ];
        };

        postiz-redis = {
          image = "docker.io/library/redis:7.2-alpine";
          networks = [ network ];
          volumes = [ "${root}/redis:/data" ];
        };

        # Temporal's visibility index only, rebuilt by Temporal, so it is kept
        # in a podman volume and not backed up.
        postiz-elasticsearch = {
          image = "docker.io/library/elasticsearch:7.17.27";
          networks = [ network ];
          environment = {
            "discovery.type" = "single-node";
            ES_JAVA_OPTS = "-Xms256m -Xmx256m";
            "xpack.security.enabled" = "false";
            "cluster.routing.allocation.disk.threshold_enabled" = "true";
            "cluster.routing.allocation.disk.watermark.low" = "512mb";
            "cluster.routing.allocation.disk.watermark.high" = "256mb";
            "cluster.routing.allocation.disk.watermark.flood_stage" = "128mb";
          };
          volumes = [ "postiz-elasticsearch:/usr/share/elasticsearch/data" ];
        };

        # Creates its databases and index on first start.
        postiz-temporal = {
          image = "docker.io/temporalio/auto-setup:1.28.1";
          networks = [ network ];
          dependsOn = [
            "postiz-postgres"
            "postiz-elasticsearch"
          ];
          environment = {
            DB = "postgres12";
            DB_PORT = "5432";
            POSTGRES_USER = "postiz";
            POSTGRES_SEEDS = "postiz-postgres";
            ENABLE_ES = "true";
            ES_SEEDS = "postiz-elasticsearch";
            ES_VERSION = "v7";
            TEMPORAL_NAMESPACE = "default";
            DYNAMIC_CONFIG_FILE_PATH = "config/dynamicconfig/development-sql.yaml";
          };
          environmentFiles = [ config.sops.secrets."postiz-temporal-env".path ];
          volumes = [
            "${dynamicConfig}:/etc/temporal/config/dynamicconfig/development-sql.yaml:ro"
          ];
        };

        postiz = {
          image = "ghcr.io/gitroomhq/postiz-app:v2.28.0";
          networks = [ network ];
          dependsOn = [
            "postiz-postgres"
            "postiz-redis"
            "postiz-temporal"
          ];
          ports = [ "127.0.0.1:${toString port}:5000" ];
          # Postiz fetches its own media from https://${host}/uploads before
          # publishing it, through an SSRF guard that refuses private IPs. The
          # host's resolver (MagicDNS, then AdGuard) answers ${host} with the
          # LAN address, so the container asks public DNS for names outside
          # its podman network instead, and reaches the media through
          # Cloudflare like the platforms do.
          extraOptions = [
            "--dns=1.1.1.1"
            "--dns=1.0.0.1"
          ];
          environment = {
            MAIN_URL = "https://${host}";
            FRONTEND_URL = "https://${host}";
            NEXT_PUBLIC_BACKEND_URL = "https://${host}/api";
            BACKEND_INTERNAL_URL = "http://localhost:3000";
            REDIS_URL = "redis://postiz-redis:6379";
            TEMPORAL_ADDRESS = "postiz-temporal:7233";
            IS_GENERAL = "true";
            DISABLE_REGISTRATION = "true";
            RUN_CRON = "true";
            STORAGE_PROVIDER = "local";
            UPLOAD_DIRECTORY = "/uploads";
            NEXT_PUBLIC_UPLOAD_DIRECTORY = "/uploads";
            # Channel tokens are encrypted with ENCRYPTION_KEY (postiz-env).
            ENCRYPTION_PROVIDER = "local";
          };
          environmentFiles = [ config.sops.secrets."postiz-env".path ];
          volumes = [
            "${root}/uploads:/uploads"
            "${root}/config:/config"
          ];
        };
      };

      systemd.services = {
        podman-network-postiz = {
          description = "Podman network for Postiz";
          wantedBy = [ "multi-user.target" ];
          after = [ "podman.service" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
          };
          path = [ pkgs.podman ];
          script = ''
            podman network exists ${network} || podman network create ${network}
          '';
        };
      }
      # Every container joins the network, so start them after it exists.
      //
        lib.genAttrs
          [
            "podman-postiz-postgres"
            "podman-postiz-redis"
            "podman-postiz-elasticsearch"
            "podman-postiz-temporal"
            "podman-postiz"
          ]
          (_: {
            requires = [ "podman-network-postiz.service" ];
            after = [ "podman-network-postiz.service" ];
          });
    };
}
