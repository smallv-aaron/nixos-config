{ inputs, ... }:

{
  flake.nixosConfigurations.acer = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };

    modules = [
      inputs.self.nixosModules.desktop
      inputs.self.nixosModules.sau
      ./_hardware-configuration.nix
      ./_hardware.nix

      (
        { pkgs, ... }:
        {
          networking.hostName = "acer";

          my.sshFrom = [ "lenovo" ];
          my.rustdeskDrm = true;

          # Weekly check for upstream fixes this config waits on.
          home-manager.users.smallv.imports = [ ../../../home/uptrail.nix ];

          # YouTube video production: screen recording, editing, media
          # conversion, graphics, VoiceStudio for voice (TTS/dictation), and
          # Kinoklip as a second editor. Uploading to the Chinese platforms
          # is sau (services/sau.nix).
          programs.obs-studio.enable = true;
          environment.systemPackages = [
            pkgs.kdePackages.kdenlive
            inputs.kinoklip.packages.${pkgs.stdenv.hostPlatform.system}.default
            pkgs.ffmpeg
            pkgs.inkscape
            inputs.voicestudio.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];

          # VoiceStudio's first run installs uv's generic-Linux CPython and
          # PyTorch wheels into ~/.config/VoiceStudio, which need a standard
          # ELF loader (upstream docs/install/nix.md).
          programs.nix-ld.enable = true;

          # Syncthing keeps its data on the second disk.
          services.syncthing.guiAddress = "127.0.0.1:8385";
          systemd.services.syncthing = {
            requires = [ "mnt-smallv.mount" ];
            after = [ "mnt-smallv.mount" ];
          };

          # Set this to the release used for the initial Acer installation.
          system.stateVersion = "26.05";
        }
      )
    ];
  };
}
