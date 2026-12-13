{ ... }:

{
  flake.nixosModules.restic = { config, pkgs, ... }: {
    sops.secrets."restic-repository-password" = {
      sopsFile = ../../secrets/secrets.yaml;
      key = "restic/repository_password";
    };

    services.restic.backups.server = {
      repository = "/mnt/Backup/Backups/restic";
      passwordFile = config.sops.secrets."restic-repository-password".path;
      initialize = true;

      paths = [
        "/mnt/Backup/Photos/Immich"
        "/var/lib/immich-backup"
        "/mnt/Backup/Documents/Paperless"
        "/var/lib/paperless"
        "/var/lib/paperless-backup"
        "/var/lib/jellyfin"
      ];

      backupPrepareCommand = ''
        install -d -o postgres -g postgres -m 0700 /var/lib/immich-backup
        install -d -o postgres -g postgres -m 0700 /var/lib/paperless-backup

        runuser -u postgres -- pg_dump \
          --format=custom \
          immich \
          --file=/var/lib/immich-backup/immich.dump

        runuser -u postgres -- pg_dump \
          --format=custom \
          paperless \
          --file=/var/lib/paperless-backup/paperless.dump

        runuser -u postgres -- pg_dumpall \
          --globals-only \
          --file=/var/lib/immich-backup/globals.sql
      '';

      backupCleanupCommand = ''
        rm -f /var/lib/immich-backup/immich.dump
        rm -f /var/lib/immich-backup/globals.sql
        rm -f /var/lib/paperless-backup/paperless.dump
      '';

      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
      };

      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 5"
        "--keep-monthly 12"
      ];
    };

    systemd.services.restic-backups-server = {
      requires = [
        "mnt-Backup.mount"
        "postgresql.target"
      ];

      after = [
        "mnt-Backup.mount"
        "postgresql.target"
      ];

      path = [
        config.services.postgresql.package
        pkgs.coreutils
        pkgs.util-linux
      ];
    };
  };
}
