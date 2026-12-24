{ inputs, ... }:

{
  flake.nixosModules.niriDesktop = { pkgs, ... }: {
    programs.niri.enable = true;

    # niri-session imports the whole environment into systemd, which prints a
    # deprecation warning on the screen at every login. Silence that one
    # command; wrapping the package avoids compiling niri. Remove once
    # upstream names the variables.
    # uptrail: github:niri-wm/niri#4706 until=nixpkgs pkg=niri
    programs.niri.package = pkgs.symlinkJoin {
      name = "niri-quiet-session-${pkgs.niri.version}";
      paths = [ pkgs.niri ];
      postBuild = ''
        rm $out/bin/niri-session
        substitute ${pkgs.niri}/bin/niri-session $out/bin/niri-session \
          --replace-fail "systemctl --user import-environment" \
            "systemctl --user import-environment 2>/dev/null"
        chmod +x $out/bin/niri-session
      '';
      inherit (pkgs.niri) meta passthru;
    };

    services.power-profiles-daemon.enable = true;
    services.system76-scheduler.enable = false;

    home-manager.sharedModules = [
      inputs.voxtype.homeManagerModules.default
    ];
  };
}
