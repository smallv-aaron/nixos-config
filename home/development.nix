{
  config,
  pkgs,
  ...
}:
{
  imports = [
    ./beam.nix
    ./claude-code.nix
  ];

  # typst-studio, the slide design system, as a local Typst package: decks
  # `#import "@local/studio:0.1.0": *`. Linked live, so edits show at once.
  # Clone it to ~/Projects/typst-studio on each machine.
  xdg.dataFile."typst/packages/local/studio/0.1.0".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/Projects/typst-studio";

  xdg.configFile."doom".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/doom";

  services.emacs = {
    enable = true;
    package = pkgs.emacs-pgtk;
    client.enable = true;
  };

  # Target profile for converting Display P3 (and other tagged) photos to sRGB.
  home.sessionVariables.SRGB_ICC = "${pkgs.colord}/share/color/icc/colord/sRGB.icc";

  programs.fish.interactiveShellInit = ''
    fish_add_path $HOME/.config/emacs/bin
  '';

  home.packages =
    (with pkgs; [
      gh
      rust-analyzer
      lua-language-server
      rustfmt
      lazygit
      tailwindcss-language-server

      # services.emacs runs the daemon but does not put emacs/emacsclient on PATH.
      emacs-pgtk
      discount
      shellcheck
      unzip
      wget

      inotify-tools
      nodejs

      # Photo exports for outside_inside (tools/media/export): resize, sRGB
      # conversion and metadata stripping, then a metadata check.
      imagemagick
      exiftool

      # Slides and handouts from Org: Typst with Touying built in from nixpkgs
      # (nothing is downloaded at compile time), and its language server.
      (typst.withPackages (ps: [ ps.touying ]))
      tinymist
    ])
    ++ (with pkgs.beam29Packages; [
      (elixir-ls.override {
        elixir = elixir_1_20;
      })
    ]);
}
