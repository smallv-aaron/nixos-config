{ config, ... }:

{
  # Laptops and desktops: graphical sessions, input methods, audio, and the
  # desktop Home Manager profile.
  flake.nixosModules.desktop =
    { lib, pkgs, ... }:
    {
      imports = with config.flake.nixosModules; [
        base
        desktopPackages
        cosmicDesktop
        niriDesktop
        fcitx5
        rustdeskDesktop
        localCa
      ];

      boot.loader.systemd-boot.configurationLimit = 3;

      services.pipewire = {
        enable = true;
        pulse.enable = true;
      };

      # NixOS 26.11 orders tailscaled after network-online.target. greetd is
      # Type=idle, so that held the login screen back until Wi-Fi came up
      # (about 6s). tailscaled copes with the network appearing later.
      systemd.services.tailscaled = {
        after = lib.mkForce [ ];
        wants = lib.mkForce [ ];
      };

      # Taildrop both ways without sudo. Send: tailscale file cp FILE
      # iphone172:. Receive: files shared from the iPhone (Share > Tailscale)
      # land in ~/Downloads; same-named files get a number suffix.
      services.tailscale.extraSetFlags = [ "--operator=smallv" ];
      systemd.user.services.taildrop-receive = {
        description = "Move Taildrop files into ~/Downloads";
        wantedBy = [ "default.target" ];
        serviceConfig = {
          ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p %h/Downloads";
          ExecStart = "${pkgs.tailscale}/bin/tailscale file get --loop --conflict=rename %h/Downloads";
          Restart = "always";
          RestartSec = 30;
        };
      };

      home-manager.users.smallv.imports = [ ../../home/desktop-profile.nix ];
    };
}
