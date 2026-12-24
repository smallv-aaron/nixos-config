{
  config,
  pkgs,
  ...
}:

let
  # Where the live-linked Kakoune files are edited.
  kakDir = "${config.home.homeDirectory}/nixos-config/home/kak";

  # Kakoune wrapped with the plugins from ./kak/plugins.nix
  kakoune = pkgs.wrapKakoune kakouneUnwrapped {
    plugins = builtins.attrValues (import ./kak/plugins.nix { inherit pkgs; });
  };

  # Fixes a segfault that Peneira triggers when a filtered candidate list is
  # exactly 23 bytes: https://github.com/mawww/kakoune/issues/5593
  # Remove once a Kakoune release includes the fix (this builds from source).
  # uptrail: github:mawww/kakoune#5600 until=nixpkgs pkg=kakoune-unwrapped
  kakouneUnwrapped = pkgs.kakoune-unwrapped.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./patches/kakoune-string-assign-overflow.patch ];
  });

  # kak-tree-sitter config pointing every language at Helix's prebuilt
  # grammars, so nothing is fetched or compiled (no `ktsctl`). The queries are
  # Helix's too, copied with their `; inherits:` lines expanded.
  kakTreeSitterConfig =
    pkgs.runCommand "kak-tree-sitter-config"
      {
        nativeBuildInputs = [
          pkgs.kak-tree-sitter
          pkgs.python3
        ];
      }
      ''
        ktsctl default-config > default.toml
        mkdir $out
        python3 -I ${./kak-tree-sitter/config.py} default.toml ${pkgs.helix.runtime} $out/queries \
          > $out/config.toml
      '';

  # Kakeidoscope executable
  kakouneKakeidoscope =
    let
      source = pkgs.fetchzip {
        url = "https://git.sr.ht/~orchid/kakeidoscope/archive/8b41d66fb705fd8ad6896b84bf2d9b51b595e72c.tar.gz";
        hash = "sha256:0ch7dlmrp3z2n81syp717x62c8a2jp1ir48ma44i8rvmyhsnx565";
      };
    in
    pkgs.rustPlatform.buildRustPackage {
      pname = "kakeidoscope";
      version = "1.0.0-unstable-2026-10-25";

      src = source;

      cargoLock.lockFile = "${source}/Cargo.lock";
    };
in
{
  # Helix configuration
  xdg.configFile."helix".source = ./helix;

  # Neovim configuration
  xdg.configFile."nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/home/nvim";

  # Kakoune configuration. The files you edit (kakrc, colors, user scripts)
  # are linked live, so a change needs only `:source %val{config}/kakrc` or a
  # restart. Kakoune's runtime scripts and the plugins from ./kak/plugins.nix
  # come from the store: a user autoload directory replaces the runtime one,
  # so they are linked back in.
  xdg.configFile."kak/kakrc".source = config.lib.file.mkOutOfStoreSymlink "${kakDir}/kakrc";
  xdg.configFile."kak/colors".source = config.lib.file.mkOutOfStoreSymlink "${kakDir}/colors";
  xdg.configFile."kak/autoload/user".source =
    config.lib.file.mkOutOfStoreSymlink "${kakDir}/autoload/user";
  xdg.configFile."kak/autoload/rc".source = "${kakoune}/share/kak/autoload/rc";
  xdg.configFile."kak/autoload/plugins".source = "${kakoune}/share/kak/autoload/plugins";

  xdg.configFile."kak-tree-sitter/config.toml".source = "${kakTreeSitterConfig}/config.toml";

  home.packages = [
    pkgs.helix
    kakoune
    # Tree-sitter highlighting server for Kakoune (started from kakrc).
    pkgs.kak-tree-sitter
    # Used by Kakoune's filetype detection (rc/detection/file.kak).
    pkgs.file
    pkgs.python3
    pkgs.luajit
    kakouneKakeidoscope

    # Formatters used by Neovim's Conform (resolved through PATH, not Mason).
    pkgs.stylua
    pkgs.shfmt
    # Nix formatter, used by Conform, Helix, and nixd in Kakoune.
    pkgs.nixfmt

    # Neovim's tree-sitter parsers are compiled locally.
    pkgs.gcc
    pkgs.tree-sitter

    # Nix language server for Neovim, Helix, and Kakoune.
    pkgs.nixd

    pkgs.kakoune-lsp
  ];
}
