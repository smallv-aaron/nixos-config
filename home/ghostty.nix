{ ... }:

# Ghostty, the default terminal (ported from wezterm.lua; WezTerm stays
# installed as a fallback). Home Manager also runs a Ghostty user service, so
# new windows open from an already running instance.
{
  programs.ghostty = {
    enable = true;

    settings = {
      font-family = "JetBrainsMono Nerd Font Mono";
      font-size = 16;
      adjust-cell-height = "10%";

      theme = "everforest";
      background-opacity = 0.9;
      window-decoration = "server";
      window-padding-x = 12;
      window-padding-y = "10,8";
      # Keep the padding the theme's background, not the edge cell's.
      window-padding-color = "background";

      # Copy Ghostty's terminfo to SSH hosts (or fall back to xterm-256color),
      # so remote shells and TUIs know the terminal.
      shell-integration-features = "ssh-terminfo,ssh-env";

      keybind = [
        "ctrl+q=toggle_fullscreen"
        "ctrl+'=clear_screen"
      ];
    };

    # The three WezTerm schemes. Switch with `theme = ...` above (Ghostty has
    # no runtime picker; ctrl+shift+, reloads the config).
    themes = {
      everforest = {
        foreground = "D3C6AA";
        background = "272E33";
        cursor-color = "A7C080";
        cursor-text = "272E33";
        selection-background = "3D484D";
        selection-foreground = "D3C6AA";
        palette = [
          "0=#374145"
          "1=#E67E80"
          "2=#A7C080"
          "3=#DBBC7F"
          "4=#7FBBB3"
          "5=#D699B6"
          "6=#83C092"
          "7=#D3C6AA"
          "8=#4F585E"
          "9=#E67E80"
          "10=#A7C080"
          "11=#DBBC7F"
          "12=#7FBBB3"
          "13=#D699B6"
          "14=#83C092"
          "15=#E4DCC8"
        ];
      };

      catppuccin-mocha = {
        foreground = "CDD6F4";
        background = "1E1E2E";
        cursor-color = "F5E0DC";
        cursor-text = "1E1E2E";
        selection-background = "45475A";
        selection-foreground = "CDD6F4";
        palette = [
          "0=#45475A"
          "1=#F38BA8"
          "2=#A6E3A1"
          "3=#F9E2AF"
          "4=#89B4FA"
          "5=#F5C2E7"
          "6=#94E2D5"
          "7=#BAC2DE"
          "8=#585B70"
          "9=#F38BA8"
          "10=#A6E3A1"
          "11=#F9E2AF"
          "12=#89B4FA"
          "13=#F5C2E7"
          "14=#94E2D5"
          "15=#A6ADC8"
        ];
      };

      tokyonight = {
        foreground = "C0CAF5";
        background = "1A1B26";
        cursor-color = "C0CAF5";
        cursor-text = "1A1B26";
        selection-background = "283457";
        selection-foreground = "C0CAF5";
        palette = [
          "0=#15161E"
          "1=#F7768E"
          "2=#9ECE6A"
          "3=#E0AF68"
          "4=#7AA2F7"
          "5=#BB9AF7"
          "6=#7DCFFF"
          "7=#A9B1D6"
          "8=#414868"
          "9=#F7768E"
          "10=#9ECE6A"
          "11=#E0AF68"
          "12=#7AA2F7"
          "13=#BB9AF7"
          "14=#7DCFFF"
          "15=#C0CAF5"
        ];
      };
    };
  };
}
