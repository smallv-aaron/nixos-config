{ ... }:

{
  # RustDesk. With my.rustdeskDrm, it runs as a root service that captures the
  # screen straight from DRM/KMS (libdrmtap) and injects input through uinput,
  # so it needs no Wayland portal. That is what makes it work on niri, which
  # has no RemoteDesktop portal. nixpkgs builds RustDesk without the `drm`
  # feature, so this rebuilds it with that feature (a long, uncached compile).
  #
  # After switching, open RustDesk once and turn on Settings > "Use DRM screen
  # capture" (the allow-drm-capture option; off by default upstream).
  flake.nixosModules.rustdeskDesktop =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      libdrmtap = pkgs.callPackage ./_libdrmtap.nix { };

      rustdeskDrm = pkgs.rustdesk-flutter.overrideAttrs (old: {
        cargoBuildFeatures = old.cargoBuildFeatures ++ [
          "drm"
          # Lets the service wake a blanked display: DRM capture needs an
          # active CRTC.
          "drm-wake"
        ];
        # The loader only accepts the deb's fixed path when running as root.
        postPatch = (old.postPatch or "") + ''
          substituteInPlace ../libs/scrap/src/common/drmtap_dl.rs \
            --replace-fail '"/usr/lib/rustdesk/libdrmtap.so.0"' \
                           '"${libdrmtap}/lib/libdrmtap.so.0"'
        '';
      });

      package = if config.my.rustdeskDrm then rustdeskDrm else pkgs.rustdesk-flutter;
    in
    {
      options.my.rustdeskDrm = lib.mkEnableOption "RustDesk's root service with DRM/KMS capture";

      config = lib.mkMerge [
        { environment.systemPackages = [ package ]; }

        (lib.mkIf config.my.rustdeskDrm {
          hardware.uinput.enable = true;

          # Upstream's res/rustdesk.service, with NixOS paths. The service
          # starts the per-user `--server` through sudo, so it needs the
          # setuid wrappers and the system profile on PATH.
          systemd.services.rustdesk = {
            description = "RustDesk";
            wantedBy = [ "multi-user.target" ];
            requires = [ "network.target" ];
            after = [ "systemd-user-sessions.service" ];
            path = [
              "/run/wrappers"
              "/run/current-system/sw"
            ];
            environment = {
              PULSE_LATENCY_MSEC = "60";
              PIPEWIRE_LATENCY = "1024/48000";
            };
            serviceConfig = {
              ExecStart = "${package}/bin/rustdesk --service";
              # Stops the --tray and --server processes too.
              ExecStop = "${pkgs.procps}/bin/pkill -f \"rustdesk --\"";
              PIDFile = "/run/rustdesk.pid";
              KillMode = "mixed";
              TimeoutStopSec = 30;
              LimitNOFILE = 100000;
            };
          };
        })
      ];
    };
}
