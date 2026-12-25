{ inputs, pkgs, ... }:

# Weekly uptrail check of this config (~/Projects/uptrail). It reads the
# `uptrail:` tags and uptrail.toml, and sends a desktop notification when an
# upstream fix has landed (READY), is one `nix flake update` away (UPDATE),
# or a tag couldn't be checked. Quiet otherwise. Full output:
# `journalctl --user -u uptrail`. It also refreshes uptrail.status.json,
# which makes every host's rebuild warn once a fix reaches the lock
# (nix/roles/base.nix); commit it with the next config change.
let
  uptrail = inputs.uptrail.packages.${pkgs.stdenv.hostPlatform.system}.default;

  check = pkgs.writeShellApplication {
    name = "uptrail-weekly";
    # nix: version checks for pkg= tags; gh: GitHub token.
    runtimeInputs = [ uptrail pkgs.nix pkgs.gh pkgs.libnotify pkgs.gnugrep pkgs.gawk ];
    text = ''
      config="$HOME/nixos-config"
      out=$(uptrail check --write "$config") && code=0 || code=$?
      printf '%s\n' "$out"
      summary() { grep -E "^($1) " <<<"$out" | awk '{ print $1, $3 }' || true; }
      case $code in
        0) ;;
        1) notify-send -a uptrail -i software-update-available \
             "Upstream fixes have landed" "$(summary 'READY|UPDATE')" ;;
        *) notify-send -a uptrail -u critical -i dialog-warning \
             "uptrail couldn't check everything" \
             "$(summary 'INVALID|UNKNOWN')
      See: journalctl --user -u uptrail"
           exit 1 ;;
      esac
    '';
  };
in
{
  home.packages = [ uptrail ];

  systemd.user.services.uptrail = {
    Unit.Description = "Check whether upstream fixes for config workarounds have landed";
    Service = {
      Type = "oneshot";
      ExecStart = "${check}/bin/uptrail-weekly";
    };
  };

  systemd.user.timers.uptrail = {
    Unit.Description = "Weekly uptrail check";
    Timer = {
      OnCalendar = "Mon 10:00";
      Persistent = true; # runs at next login if the Acer was off
      RandomizedDelaySec = "10m";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
