{ ... }:

{
  flake.nixosModules.miniflux =
    { config, pkgs, ... }:
    let
      port = 8090;
      feeds = ./miniflux-feeds.opml;

      # Created once on first boot; read it with
      #   sudo cat /var/lib/miniflux-admin/credentials
      # The feed import below logs in with it, so change the password here
      # (then restart miniflux-import-feeds), not only in the web UI.
      credentials = "/var/lib/miniflux-admin/credentials";
    in
    {
      services.miniflux = {
        enable = true;
        # The system Postgres (postgresql.nix), with a miniflux database.
        createDatabaseLocally = true;
        adminCredentialsFile = credentials;
        config = {
          # Reached through Caddy at https://miniflux.home.arpa.
          LISTEN_ADDR = "127.0.0.1:${toString port}";
          BASE_URL = "https://miniflux.home.arpa";
        };
      };

      systemd.services.miniflux-admin-credentials = {
        description = "Create the Miniflux admin login";
        before = [ "miniflux.service" ];
        requiredBy = [ "miniflux.service" ];
        unitConfig.ConditionPathExists = "!${credentials}";
        serviceConfig = {
          Type = "oneshot";
          StateDirectory = "miniflux-admin";
          StateDirectoryMode = "0700";
          UMask = "0077";
        };
        path = [ pkgs.openssl ];
        script = ''
          printf 'ADMIN_USERNAME=smallv\nADMIN_PASSWORD=%s\n' \
            "$(openssl rand -base64 18)" > ${credentials}
        '';
      };

      # Subscribes to the feeds in miniflux-feeds.opml. Miniflux skips feeds
      # already subscribed, so this runs again whenever the list changes and
      # only adds the new ones. Removing a feed from the list doesn't
      # unsubscribe it; delete it in the web UI too.
      systemd.services.miniflux-import-feeds = {
        description = "Import the feed list into Miniflux";
        after = [ "miniflux.service" ];
        requires = [ "miniflux.service" ];
        wantedBy = [ "multi-user.target" ];
        restartTriggers = [ feeds ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          EnvironmentFile = credentials;
          DynamicUser = true;
        };
        path = [ pkgs.curl ];
        script = ''
          curl --fail-with-body --silent --show-error \
            --retry 10 --retry-connrefused --retry-delay 3 \
            --user "$ADMIN_USERNAME:$ADMIN_PASSWORD" \
            --header "Content-Type: application/xml" \
            --data-binary @${feeds} \
            http://127.0.0.1:${toString port}/v1/import
        '';
      };
    };
}
