{ ... }:

{
  flake.nixosModules.immich = { pkgs, ... }: {
    services.immich = {
      enable = true;
      package = pkgs.immich;
      mediaLocation = "/mnt/Backup/Photos/Immich";
      host = "127.0.0.1";
      openFirewall = false;
    };

    # Temporary: nixos-26.11 bumped openexr to 3.5.4, whose Python bindings
    # pin newer build tools than 26.11 has, so immich-ml failed to build.
    # This is the fix from NixOS/nixpkgs#601430; delete this overlay once
    # its backport (NixOS/nixpkgs#601538) reaches nixos-26.11.
    nixpkgs.overlays = [
      (final: prev: {
        pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
          (pyFinal: pyPrev: {
            openexr = pyPrev.openexr.overridePythonAttrs {
              postPatch = ''
                sed -i 's/==[^"]*"/"/g' pyproject.toml
              '';
            };
          })
        ];
      })
    ];

    # Ensure the external media disk is mounted before Immich starts.
    systemd.services.immich-server = {
      requires = [ "mnt-Backup.mount" ];
      after = [ "mnt-Backup.mount" ];
    };
  };
}
