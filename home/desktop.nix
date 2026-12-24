{
  config,
  inputs,
  pkgs,
  ...
}:

{
  imports = [
    inputs.noctalia.homeModules.default
    ./zathura.nix
    ./ghostty.nix
  ];

  programs.noctalia = {
    enable = true;
    # The module comes from Noctalia's flake, the package from nixos-unstable
    # (nix/overlays/unstable.nix), which is prebuilt. Keep the two versions
    # close: the module writes the config this package reads.
    package = pkgs.noctalia;
    systemd.enable = true;

    # Show the bar only on empty workspaces. It never reserves space, so
    # windows always use the full height.
    settings.bar.default = {
      smart_auto_hide = true;
      reserve_space = false;
    };
  };

  # Linked live: niri reloads the file on save (and keeps the last good
  # config if it has an error), so edits need no rebuild.
  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/niri-config.kdl";

  # Apps that register handlers (`xdg-mime default`, Claude Code's
  # claude-cli:// handler) rewrite mimeapps.list in place, turning the
  # symlink into a regular file that blocks the next activation. All the
  # associations are declared here, so overwrite it.
  xdg.configFile."mimeapps.list".force = true;

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "image/jpeg" = "qimgv.desktop";
      "image/png" = "qimgv.desktop";
      "image/gif" = "qimgv.desktop";
      "image/webp" = "qimgv.desktop";
      "image/tiff" = "qimgv.desktop";
      "image/bmp" = "qimgv.desktop";
      "image/avif" = "qimgv.desktop";
      "image/svg+xml" = "qimgv.desktop";
      "video/mpeg" = "mpv.desktop";
      "video/x-mpeg2" = "mpv.desktop";
      "video/mp4v-es" = "mpv.desktop";
      "video/x-m4v" = "mpv.desktop";
      "video/mp4" = "mpv.desktop";
      "video/divx" = "mpv.desktop";
      "video/vnd.divx" = "mpv.desktop";
      "video/msvideo" = "mpv.desktop";
      "video/x-msvideo" = "mpv.desktop";
      "video/ogg" = "mpv.desktop";
      "video/quicktime" = "mpv.desktop";
      "video/x-ms-asf" = "mpv.desktop";
      "video/x-ms-wmv" = "mpv.desktop";
      "video/x-avi" = "mpv.desktop";
      "video/avi" = "mpv.desktop";
      "video/flv" = "mpv.desktop";
      "video/x-flv" = "mpv.desktop";
      "video/x-theora" = "mpv.desktop";
      "video/x-theora+ogg" = "mpv.desktop";
      "video/x-matroska" = "mpv.desktop";
      "video/mkv" = "mpv.desktop";
      "video/webm" = "mpv.desktop";
      "video/x-ogm" = "mpv.desktop";
      "video/x-ogm+ogg" = "mpv.desktop";
      "video/mp2t" = "mpv.desktop";
      "video/3gp" = "mpv.desktop";
      "video/3gpp" = "mpv.desktop";
      "video/3gpp2" = "mpv.desktop";
      "video/dv" = "mpv.desktop";
      "video/vnd.avi" = "mpv.desktop";
      "application/pdf" = "zathura.desktop";
      "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
    };
  };

  # Start Noctalia only inside a Niri session, not COSMIC.
  systemd.user.services.noctalia.Service.ExecCondition =
    "${pkgs.writeShellScript "noctalia-niri-only" ''
      test "''${XDG_CURRENT_DESKTOP:-}" = "niri" ||
      test "''${XDG_CURRENT_DESKTOP:-}" = "Niri"
    ''}";

  home.packages = [
    pkgs.fuzzel
    # Fallback terminal; Ghostty (ghostty.nix) is the default.
    pkgs.wezterm
    pkgs.satty
    pkgs.nerd-fonts.jetbrains-mono
    pkgs.nerd-fonts.symbols-only
    pkgs.symbola
    pkgs.zathura
    # Presenter console for PDF slides: next slide, timer and notes on the
    # laptop, the slide alone on the projector. Touying decks bring a .pdfpc.
    pkgs.pdfpc

    # Niri runs this at login. Opening the apps one after the other fixes
    # their order: Brave Origin on the left, TUIOS to its right, each half
    # the screen (full width on Lenovo). Set the terminal's width once its
    # window is up.
    (pkgs.writeShellApplication {
      name = "niri-startup-apps";
      runtimeInputs = [
        pkgs.jq
      ];
      text = ''
        # Print the id of the first window with this app id, waiting up to 30s.
        wait_for_window() {
          for _ in $(seq 150); do
            id=$(niri msg -j windows |
              jq -r --arg app "$1" 'map(select(.app_id == $app)) | .[0].id // empty')
            if [ -n "$id" ]; then
              echo "$id"
              return 0
            fi
            sleep 0.2
          done
          return 1
        }

        brave-origin &
        if browser=$(wait_for_window brave-origin); then
          niri msg action focus-window --id "$browser"
        fi

        # Half width, except on Lenovo's laptop screen, where windows open
        # full width.
        width=50%
        if [ "$(niri msg -j focused-output | jq -r .name)" = eDP-1 ]; then
          width=100%
        fi

        ghostty -e tuios attach &
        if terminal=$(wait_for_window com.mitchellh.ghostty); then
          niri msg action set-window-width --id "$terminal" "$width"
        fi
      '';
    })
  ];

  xdg.configFile."wezterm/wezterm.lua".source = ./wezterm.lua;

  # On COSMIC, Fcitx5's Wayland input-method frontend re-sends every key
  # through a virtual keyboard, and cosmic-comp then drops NumLock (LED off,
  # NumLock key stops toggling). There, run Fcitx5 without that frontend and
  # point GTK and Qt apps at Fcitx5 directly, as on GNOME. niri is unchanged.
  # This replaces the package's autostart entry, which both sessions run.
  xdg.configFile."autostart/org.fcitx.Fcitx5.desktop".text = ''
    [Desktop Entry]
    Name=Fcitx 5
    Exec=${pkgs.writeShellScript "fcitx5-autostart" ''
      if [ "$XDG_CURRENT_DESKTOP" = COSMIC ]; then
        exec fcitx5 --disable=waylandim
      fi
      exec fcitx5
    ''}
    Icon=fcitx
    NoDisplay=true
    Terminal=false
    Type=Application
    X-GNOME-AutoRestart=false
  '';

  # start-cosmic runs a fish login shell (with XDG_CURRENT_DESKTOP already
  # set) to build the session's environment, so apps inherit these.
  programs.fish.loginShellInit = ''
    if test "$XDG_CURRENT_DESKTOP" = COSMIC
      set -gx GTK_IM_MODULE fcitx
      set -gx QT_IM_MODULE fcitx
    end
  '';

  # Manage all Fcitx5 themes from the repository.
  xdg.dataFile."fcitx5/themes".source = ./files/fcitx5/themes;

  # Manage Classic UI settings, preserving existing preferences.
  xdg.configFile."fcitx5/conf/classicui.conf" = {
    force = true;
    text = ''
      # Vertical Candidate List
      Vertical Candidate List=False
      # Use mouse wheel to go to prev or next page
      WheelForPaging=True
      # Font
      Font="Sans 16"
      # Menu Font
      MenuFont="Sans 16"
      # Tray Font
      TrayFont="Sans Bold 16"
      # Tray Label Outline Color
      TrayOutlineColor=#000000
      # Tray Label Text Color
      TrayTextColor=#ffffff
      # Prefer Text Icon
      PreferTextIcon=False
      # Show Layout Name In Icon
      ShowLayoutNameInIcon=True
      # Use input method language to display text
      UseInputMethodLanguageToDisplayText=True
      # Theme
      Theme=lost-temple
      # Dark Theme
      DarkTheme=lost-temple
      # Follow system light/dark color scheme
      UseDarkTheme=False
      # Follow system accent color if it is supported by theme and desktop
      UseAccentColor=True
      # Use Per Screen DPI on X11
      PerScreenDPI=False
      # Force font DPI on Wayland
      ForceWaylandDPI=0
      # Enable fractional scale under Wayland
      EnableFractionalScale=True
    '';
  };
}
