{ inputs, ... }:

{
  flake.nixosConfigurations.beelink = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };

    modules = with inputs.self.nixosModules; [
      server
      ./_hardware-configuration.nix
      ./_hardware.nix

      adguardhome
      caddy
      elsewhere
      elsewhereTunnel
      homepage
      immich
      jellyfin
      miniflux
      paperless
      postiz
      postgresql
      qbittorrent
      restic
      stirlingPdf

      (
        { config, ... }:
        {
          networking.hostName = "beelink";

          # Public at smallv.fyi through the Cloudflare Tunnel; the LAN name
          # redirects there (caddy.nix).
          my.elsewhere.host = "smallv.fyi";

          my.lan = {
            address = "192.168.68.133";
            subnet = "192.168.68.0/24";
          };

          my.sshFrom = [ "acer" ];
          users.users.smallv.extraGroups = [
            "video"
            "render"
          ];

          # Syncthing keeps its data on the backup disk.
          systemd.services.syncthing = {
            requires = [ "mnt-Backup.mount" ];
            after = [ "mnt-Backup.mount" ];
          };

          # Make the LAN reachable from the tailnet.
          services.tailscale = {
            useRoutingFeatures = "server";
            extraSetFlags = [ "--advertise-routes=${config.my.lan.subnet}" ];
          };

          system.stateVersion = "26.05";
        }
      )
    ];
  };
}
