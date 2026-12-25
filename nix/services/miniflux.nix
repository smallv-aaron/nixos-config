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
      # (then restart miniflux-sync-feeds), not only in the web UI.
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

      # Makes the subscriptions match miniflux-feeds.opml whenever the list
      # changes: adds and moves feeds, unsubscribes from feeds not listed,
      # and skips entries older than 30 days (see miniflux-sync-feeds.py).
      # Feeds and block rules set in the web UI don't survive it.
      systemd.services.miniflux-sync-feeds = {
        description = "Sync Miniflux with the feed list";
        after = [ "miniflux.service" ];
        requires = [ "miniflux.service" ];
        wantedBy = [ "multi-user.target" ];
        restartTriggers = [
          feeds
          ./miniflux-sync-feeds.py
        ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          EnvironmentFile = credentials;
          DynamicUser = true;
          ExecStart = "${pkgs.python3}/bin/python3 ${./miniflux-sync-feeds.py} ${feeds} http://127.0.0.1:${toString port} 30d";
        };
      };
    };
}
