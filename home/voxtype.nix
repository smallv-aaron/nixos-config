{ inputs, pkgs, ... }:

let
  voxtypePackages = inputs.voxtype.packages.${pkgs.stdenv.hostPlatform.system};

  # nixpkgs 26.11's Rust setup hook makes onig_sys and libsqlite3-sys link the
  # system Oniguruma and SQLite instead of their bundled copies, but voxtype's
  # flake (v1.3.2) doesn't list them as build inputs, so the
  # build fails. Remove this once upstream adds them.
  voxtypeUnwrapped = voxtypePackages.voxtype-onnx-unwrapped.overrideAttrs (old: {
    buildInputs = (old.buildInputs or [ ]) ++ [
      pkgs.oniguruma
      pkgs.sqlite
    ];
  });

  # The flake's `onnx` package is a wrapper (ONNX Runtime paths) around the
  # unwrapped build; point it at the fixed one.
  voxtype = voxtypePackages.onnx.overrideAttrs { paths = [ voxtypeUnwrapped ]; };
in
{
  programs.voxtype = {
    enable = true;
    package = voxtype;

    # Parakeet (ONNX). The model is downloaded by `voxtype setup model` into
    # ~/.local/share/voxtype/models; voxtype resolves the bare name there.
    engine = "parakeet";

    service.enable = true;

    settings = {
      parakeet.model = "parakeet-tdt-0.6b-v3-int8";

      hotkey.enabled = false;

      output = {
        mode = "type";
        fallback_to_clipboard = true;
      };
    };
  };

  # Voxtype's TUI saves over this file, replacing Home Manager's symlink with a
  # regular file (and leaving a one-time config.toml.bak). That makes the next
  # activation refuse to clobber it. Everything is declared above, so let Home
  # Manager overwrite it; make lasting changes here, not in the TUI.
  xdg.configFile."voxtype/config.toml".force = true;
}
