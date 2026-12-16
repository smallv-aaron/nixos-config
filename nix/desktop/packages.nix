{ ... }:

{
  flake.nixosModules.desktopPackages = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      brave-origin
      mpv
      qimgv
      rustdesk-flutter
      gthumb
      wl-clipboard

      # Secrets in this repo are edited with `sops-edit secrets/<file>.yaml`.
      # Only root can read the host's age key, so it runs sops as root, in
      # nvim (or $EDITOR) by its full path, which root's PATH may lack.
      sops
      (writeShellScriptBin "sops-edit" ''
        editor=$(command -v "''${EDITOR:-nvim}") || {
          echo "sops-edit: editor ''${EDITOR:-nvim} not found" >&2
          exit 1
        }
        exec sudo SOPS_AGE_KEY_FILE=/var/lib/sops-nix/key.txt EDITOR="$editor" \
          ${sops}/bin/sops edit "$@"
      '')
    ];
  };
}
