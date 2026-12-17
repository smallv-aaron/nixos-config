{ inputs, ... }:

{
  flake.nixosConfigurations.acer = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = { inherit inputs; };

    modules = [
      inputs.self.nixosModules.desktop
      ./_hardware-configuration.nix
      ./_hardware.nix

      (
        { pkgs, ... }:
        let
          # social-auto-upload (github.com/dreammis/social-auto-upload),
          # which publishes videos to Douyin, Xiaohongshu, Kuaishou, Bilibili,
          # WeChat Channels, ... by driving a logged-in browser. It is not in
          # nixpkgs, so it lives as a checkout in ~/Projects and runs through
          # uv, inside an FHS env with the libraries that patchright's
          # downloaded Chromium and the opencv wheel expect. nixpkgs's
          # playwright browsers don't fit: they follow Playwright, not the
          # patchright release the project pins.
          #
          #   sau ...                  the project's CLI (uv run sau ...)
          #   sau-env <cmd>            anything else in the env, e.g.
          #                            sau-env patchright install chromium
          sauDir = "$HOME/Projects/social-auto-upload";
          sauEnv = pkgs.buildFHSEnv {
            name = "sau-env";
            targetPkgs =
              p: with p; [
                uv
                python312
                # Chromium
                alsa-lib
                at-spi2-atk
                at-spi2-core
                cairo
                cups
                dbus
                expat
                glib
                gtk3
                libdrm
                libgbm
                libxkbcommon
                mesa
                nspr
                nss
                pango
                systemd
                wayland
                libx11
                libxcomposite
                libxdamage
                libxext
                libxfixes
                libxrandr
                libxcb
                # opencv-python
                libGL
                zlib
                stdenv.cc.cc.lib
              ];
            # The uploaders that launch channel "chrome" (WeChat Channels,
            # Facebook, Instagram, Zhihu, ...) want Google Chrome, which
            # plays H.264 unlike Chromium, at its usual path.
            extraBwrapArgs = [
              "--ro-bind"
              "${pkgs.runCommand "sau-chrome" { } ''
                mkdir $out
                ln -s ${pkgs.google-chrome}/bin/google-chrome-stable $out/chrome
              ''}"
              "/opt/google/chrome"
            ];
            # uv uses the env's Python 3.12, not one it downloads.
            profile = ''
              export UV_PYTHON_DOWNLOADS=never
              export UV_PYTHON=python3.12
            '';
            runScript = pkgs.writeShellScript "sau-env" ''
              exec uv run --project "${sauDir}" "$@"
            '';
          };
          sau = pkgs.symlinkJoin {
            name = "sau";
            paths = [
              sauEnv
              (pkgs.writeShellScriptBin "sau" ''exec ${sauEnv}/bin/sau-env sau "$@"'')
            ];
          };
        in
        {
          networking.hostName = "acer";

          my.sshFrom = [ "lenovo" ];

          # YouTube video production: screen recording, editing, media
          # conversion, graphics, VoiceStudio for voice (TTS/dictation), and
          # Kinoklip as a second editor.
          programs.obs-studio.enable = true;
          environment.systemPackages = [
            pkgs.kdePackages.kdenlive
            inputs.kinoklip.packages.${pkgs.stdenv.hostPlatform.system}.default
            pkgs.ffmpeg
            pkgs.inkscape
            inputs.voicestudio.packages.${pkgs.stdenv.hostPlatform.system}.default
            sau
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
