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

          # AutoClip (long video to Shorts) for Claude Code. Its zero-key
          # workflow lets Claude plan the clips, so no LLM key or local model
          # is needed; transcription, cutting and rendering run here. uvx
          # fetches the pinned release and a Python 3.11 into ~/.cache/uv
          # (runs through nix-ld below); ffmpeg comes from PATH.
          home-manager.users.smallv.programs.claude-code.mcpServers.autoclip = {
            command = "${pkgs.uv}/bin/uvx";
            args = [ "autoclip-mcp@1.8.3" ];
          };

          # Kinoklip for Claude Code: its commands (project, clips, titles,
          # markers, subtitles, render) as MCP tools, local stdio only. It
          # edits project files; with Preferences > System > Local Control
          # on, it edits the project open in the window instead.
          home-manager.users.smallv.programs.claude-code.mcpServers.kinoklip = {
            command = "${inputs.kinoklip.packages.${pkgs.stdenv.hostPlatform.system}.default}/bin/kinoklip";
            args = [ "mcp" ];
          };

          # YouTube video production: screen recording, editing, media
          # conversion, graphics, VoiceStudio for voice (TTS/dictation),
          # Kinoklip as a second editor (it makes subtitles locally), and
          # auto-editor to cut silences from raw recordings. Uploading to the
          # Chinese platforms is sau (services/sau.nix).
          programs.obs-studio.enable = true;
          environment.systemPackages = [
            pkgs.kdePackages.kdenlive
            inputs.kinoklip.packages.${pkgs.stdenv.hostPlatform.system}.default
            pkgs.ffmpeg
            pkgs.auto-editor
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
