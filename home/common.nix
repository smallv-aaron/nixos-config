{
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    ./yazi
    inputs.nix-index-database.homeModules.nix-index
  ];

  home.username = "smallv";
  home.homeDirectory = "/home/smallv";
  home.stateVersion = "26.05";

  xdg.configFile."starship.toml".source = ./starship.toml;

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set -g fish_greeting
    '';

    shellAliases = {
      ll = "eza -lah";
      ls = "eza";
      cat = "bat";
      tree = "eza --tree";
      grep = "rg";
      find = "fd";
      mkdir = "mkdir -p";
    };

    shellAbbrs = {
      # Git
      g = "git";
      gs = "git status";
      gd = "git diff";
      ga = "git add";
      gc = "git commit";
      gl = "git log --oneline --graph --decorate";

      # NixOS and Home Manager
      nf = "nix flake";
      nfc = "nix flake check";
      nfu = "nix flake update";

      # Navigation
      ".." = "cd ..";
      "..." = "cd ../..";
      c = "clear";
    };
  };

  programs.atuin = {
    enable = true;
    enableFishIntegration = true;
    package = pkgs.atuin;
  };

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    package = pkgs.starship;
  };

  programs.zoxide = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
    # Leave Ctrl-R to Atuin.
    historyWidget.command = "";
  };

  # Load a project's dev shell on cd, cached by nix-direnv.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Prebuilt index: `, cmd` runs a program without installing it, and an
  # unknown command names the package that provides it.
  programs.nix-index.enable = true;
  programs.nix-index-database.comma.enable = true;

  programs.git = {
    enable = true;
    settings = {
      user.name = "SmallV";
      user.email = "ropeadope2021@gmail.com";
      init.defaultBranch = "main";
      merge.conflictStyle = "zdiff3";
    };
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      line-numbers = true;
    };
  };

  programs.jujutsu = {
    enable = true;
    settings.user = {
      name = "SmallV";
      email = "ropeadope2021@gmail.com";
    };
  };

  programs.btop.enable = true;

  programs.tealdeer = {
    enable = true;
    settings.updates.auto_update = true;
  };

  programs.nushell = {
    enable = true;
    package = pkgs.nushell;
    # Keep the pre-26.11 default.
    loadSessionVariables = false;
  };

  home.packages =
    (with pkgs; [
      bat
      eza
      fd
      ripgrep
      dust
      procs
      jq
      yq-go
      difftastic
      sd
      xh
      hyperfine
      just
    ])
    ++ [
      pkgs.ncdu
    ];
}
