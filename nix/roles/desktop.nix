{ config, ... }:

{
  # Laptops and desktops: graphical sessions, input methods, audio, and the
  # desktop Home Manager profile.
  flake.nixosModules.desktop =
    { lib, ... }:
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

      home-manager.users.smallv.imports = [ ../../home/desktop-profile.nix ];
    };
}
