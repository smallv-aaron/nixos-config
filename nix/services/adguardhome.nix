{ lib, ... }:

{
  flake.nixosModules.adguardhome = { config, ... }: {
    users.groups.adguardhome = { };

    users.users.adguardhome = {
      isSystemUser = true;
      group = "adguardhome";
    };

    services.adguardhome = {
      enable = true;
      # The web UI is reached through Caddy; DNS (53) is opened below.
      openFirewall = false;
      mutableSettings = true;

      # Merged into the settings made in the web UI on every start. A list
      # replaces the UI's list whole, so the DNS rewrites live only here:
      # one made in the UI is lost at the next restart.
      settings = {
        # Declaring settings sets this too; Caddy proxies adguard.home.arpa here.
        http.address = "127.0.0.1:3000";

        # The names Caddy serves on the LAN (caddy.nix), pointed at this host.
        # postiz.smallv.fyi is public through the Cloudflare Tunnel; at home
        # and on the tailnet it resolves here instead, so uploads skip
        # Cloudflare's 100 MB cap.
        filtering.rewrites =
          map
            (domain: {
              inherit domain;
              answer = config.my.lan.address;
              enabled = true;
            })
            [
              "adguard.home.arpa"
              "elsewhere.home.arpa"
              "homepage.home.arpa"
              "immich.home.arpa"
              "jellyfin.home.arpa"
              "miniflux.home.arpa"
              "paperless.home.arpa"
              "qbittorrent.home.arpa"
              "stirling-pdf.home.arpa"
              "syncthing.home.arpa"
              "postiz.smallv.fyi"
            ];
      };
    };

    systemd.services.adguardhome.serviceConfig = {
      DynamicUser = lib.mkForce false;
      User = "adguardhome";
      Group = "adguardhome";
    };

    networking.firewall = {
      allowedTCPPorts = [ 53 ];
      allowedUDPPorts = [ 53 ];
    };
  };
}
