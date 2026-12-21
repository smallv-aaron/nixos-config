{ config, ... }:

{
  # Every host: account, Nix, SSH, locale, and the services all machines run.
  flake.nixosModules.base =
    { ... }:
    {
      imports = with config.flake.nixosModules; [
        unstableOverlay
        userSmallv
        sops
        sharedPackages
        podman
        syncthing
        tailscale
      ];

      # Unfree packages are allowed everywhere (nix/overlays/unstable.nix allows them too).
      nixpkgs.config.allowUnfree = true;

      # Nix
      nix.settings.experimental-features = [
        "nix-command"
        "flakes"
      ];

      # nh: rebuilds with a progress view and a package diff, plus weekly
      # cleanup of old generations (keeps the last 5 and anything under 14 days).
      programs.nh = {
        enable = true;
        flake = "/home/smallv/nixos-config";
        clean = {
          enable = true;
          extraArgs = "--keep-since 14d --keep 5";
        };
      };

      # Home Manager's nix-index (with its prebuilt database) answers unknown commands.
      programs.command-not-found.enable = false;

      networking.networkmanager.enable = true;

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "no";
        };
      };

      # Locale
      time.timeZone = "America/Los_Angeles";
      i18n.defaultLocale = "en_US.UTF-8";
      console.keyMap = "us";
    };
}
