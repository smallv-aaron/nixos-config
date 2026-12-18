{ ... }:

{
  # social-auto-upload (github.com/dreammis/social-auto-upload), which
  # publishes videos to Douyin, Xiaohongshu, Kuaishou, Bilibili, WeChat
  # Channels, ... by driving a logged-in browser. It is not in nixpkgs, so it
  # lives as a checkout in ~/Projects and runs through uv, inside an FHS env
  # with the libraries that patchright's downloaded Chromium and the opencv
  # wheel expect. nixpkgs's playwright browsers don't fit: they follow
  # Playwright, not the patchright release the project pins.
  #
  #   sau ...                  the project's CLI (uv run sau ...)
  #   sau-env <cmd>            anything else in the env, e.g.
  #                            sau-env patchright install chromium
  flake.nixosModules.sau =
    { pkgs, ... }:
    let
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
      environment.systemPackages = [ sau ];
    };
}
