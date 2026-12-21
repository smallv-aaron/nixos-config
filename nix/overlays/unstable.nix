{ inputs, ... }:

{
  # Packages taken from nixos-unstable instead of the stable release.
  # Kept short on purpose: each one pulls its own dependencies from unstable,
  # so only fast-moving tools whose new releases matter belong here.
  # They replace the stable versions in `pkgs` (and in Home Manager, which
  # uses the system's pkgs), so modules just refer to `pkgs.<name>`.
  # To move a package back to stable, delete it from this list.
  flake.nixosModules.unstableOverlay = {
    nixpkgs.overlays = [
      (
        final: prev:
        let
          unstable = import inputs.nixpkgs-unstable {
            system = prev.stdenv.hostPlatform.system;
            config.allowUnfree = true;
          };
        in
        {
          inherit (unstable)
            claude-code # releases several times a week
            noctalia # its own flake compiles for 25 minutes; this one is cached
            nushell # new features ship monthly
            rust-analyzer # weekly releases
            rustdesk-flutter # 26.11 gets no version backports (stuck at 1.5.0)
            ;
        }
      )
    ];
  };
}
