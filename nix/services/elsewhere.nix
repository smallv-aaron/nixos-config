{ ... }:

{
  # ELSEWHERE (Phoenix/Ash), reached through Caddy at `my.elsewhere.host`:
  # https://smallv.fyi, served from beelink through a Cloudflare Tunnel
  # (elsewhere-tunnel.nix); the vps host can serve it instead. Releases are built here from
  # ~/Projects/elsewhere with `elsewhere-deploy`; see that project's
  # docs/deployment.md.
  #
  #   /srv/elsewhere/releases/<stamp>  releases, written by smallv
  #   /srv/elsewhere/current           the release the service runs
  #   /var/lib/elsewhere               the secret key base and the release's tmp
  #
  # The database is a copy of the content inside the release (each start
  # syncs it), so it is not backed up: an older release restores its own.
  flake.nixosModules.elsewhere =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.my.elsewhere;
      user = "elsewhere";
      root = "/srv/elsewhere";
      stateDir = "/var/lib/elsewhere";
      repo = "git@github.com:smallv-aaron/elsewhere.git";

      envFile = pkgs.writeText "elsewhere.env" ''
        DATABASE_URL=ecto://${user}@localhost/${user}?socket_dir=/run/postgresql
        PHX_HOST=${cfg.host}
        PORT=${toString cfg.port}
        RELEASE_TMP=${stateDir}/tmp
        LANG=C.UTF-8
      '';

      # Runs one of the release's commands as the app. The secret key base is
      # made on first use and kept in the state directory; losing it changes
      # nothing visible (there are no sessions).
      run = pkgs.writeShellScript "elsewhere-run" ''
        set -eu
        # The release's own scripts call these.
        export PATH=${
          lib.makeBinPath (
            with pkgs;
            [
              coreutils
              gawk
              gnugrep
              gnused
            ]
          )
        }

        if [ ! -s ${stateDir}/secret_key_base ]; then
          (umask 077; ${pkgs.openssl}/bin/openssl rand -hex 64 > ${stateDir}/secret_key_base)
        fi
        SECRET_KEY_BASE=$(cat ${stateDir}/secret_key_base)
        export SECRET_KEY_BASE

        case "$1" in
          server | migrate | sync | status) exec ${root}/current/bin/"$1" ;;
          remote) exec ${root}/current/bin/${user} remote ;;
          *) echo "elsewhere: unknown command $1" >&2; exit 2 ;;
        esac
      '';

      # `elsewhere status|sync|remote`: a release command, run as the app.
      admin = pkgs.writeShellScriptBin "elsewhere" ''
        set -eu
        case "''${1-}" in
          status | sync | remote) ;;
          *) echo "usage: elsewhere status|sync|remote" >&2; exit 2 ;;
        esac
        exec sudo systemd-run --quiet --pty --wait --collect \
          --uid=${user} --gid=${user} \
          --property=EnvironmentFile=${envFile} \
          --working-directory=${stateDir} \
          ${run} "$1"
      '';

      # `elsewhere-deploy`: pull main into ~/Projects/elsewhere, check the
      # content, build a release, switch to it and restart the service (which
      # migrates and syncs before it starts).
      deploy = pkgs.writeShellScriptBin "elsewhere-deploy" ''
        set -eu
        src=$HOME/Projects/elsewhere
        dest=${root}/releases/$(date +%Y%m%d-%H%M%S)

        [ -d "$src/.git" ] || git clone ${repo} "$src"
        cd "$src"
        git checkout --quiet main
        git pull --ff-only --quiet origin main
        echo "Deploying $(git log --oneline -1)"

        export MIX_ENV=prod
        mix deps.get --only prod
        mix elsewhere.content.sync --check
        mix assets.deploy
        mix release --overwrite --path "$dest"

        # The release carries a copy of this Erlang, which links against
        # other Nix store paths. Keep them from garbage collection for as
        # long as the release exists.
        erlang=$(elixir -e 'IO.write(:code.root_dir())' | cut -d/ -f1-4)
        nix-store --realise "$erlang" --add-root "$dest/.gcroot-erlang" > /dev/null

        ln -sfn "releases/$(basename "$dest")" ${root}/current.new
        mv -T ${root}/current.new ${root}/current
        sudo systemctl restart elsewhere
        systemctl --no-pager --lines=5 status elsewhere

        # Keep the five newest releases.
        ls -1d ${root}/releases/*/ | head -n -5 | xargs -r rm -rf
      '';
    in
    {
      options.my.elsewhere = {
        host = lib.mkOption {
          type = lib.types.str;
          example = "smallv.fyi";
          description = "The site's host name: its feeds, canonical links and the only origin LiveView accepts.";
        };
        port = lib.mkOption {
          type = lib.types.port;
          default = 4001;
          description = "The local port Caddy forwards to.";
        };
      };

      config = {
        users.users.${user} = {
          isSystemUser = true;
          group = user;
        };
        users.groups.${user} = { };

        # The app logs in over the local socket as its own system user (peer
        # authentication), so there is no database password.
        services.postgresql = {
          enable = true;
          ensureDatabases = [ user ];
          ensureUsers = [
            {
              name = user;
              ensureDBOwnership = true;
            }
          ];
        };

        systemd.tmpfiles.settings."10-elsewhere" =
          let
            smallvDir = {
              d = {
                user = "smallv";
                group = "users";
                mode = "0755";
              };
            };
          in
          {
            ${root} = smallvDir;
            "${root}/releases" = smallvDir;
          };

        environment.systemPackages = [
          admin
          deploy
        ];

        # `elsewhere-deploy` restarts the service without a password prompt.
        security.sudo.extraRules = [
          {
            users = [ "smallv" ];
            commands = [
              {
                command = "/run/current-system/sw/bin/systemctl restart elsewhere";
                options = [ "NOPASSWD" ];
              }
            ];
          }
        ];

        systemd.services.elsewhere = {
          description = "ELSEWHERE";
          wantedBy = [ "multi-user.target" ];
          requires = [ "postgresql.service" ];
          after = [
            "network.target"
            "postgresql.service"
          ];
          # Nothing to run until the first deploy.
          unitConfig.ConditionPathExists = "${root}/current/bin/server";

          serviceConfig = {
            User = user;
            Group = user;
            EnvironmentFile = envFile;
            StateDirectory = "elsewhere elsewhere/tmp";
            StateDirectoryMode = "0700";
            WorkingDirectory = stateDir;
            # Migrations, then this release's content, before the code starts.
            ExecStartPre = [
              "${run} migrate"
              "${run} sync"
            ];
            ExecStart = "${run} server";
            Restart = "on-failure";
            RestartSec = 5;

            NoNewPrivileges = true;
            PrivateTmp = true;
            ProtectHome = true;
            ProtectSystem = "strict";
          };
        };
      };
    };
}
