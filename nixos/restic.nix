{
  pkgs,
  ...
}: let
  backupMount = "/mnt/backup";
  backupUuid = "B075-954D";
  backupFilesystem = "exfat";
  backupRepository = "${backupMount}/restic/loonix";
  backupPasswordFile = "/var/lib/restic/loonix-password";
  backupUnit = "restic-backups-external.service";

  backupExternal = pkgs.writeShellApplication {
    name = "backup";

    runtimeInputs = with pkgs; [
      coreutils
      libnotify
      util-linux
    ];

    text = ''
      mount_point="${backupMount}"
      expected_uuid="${backupUuid}"
      expected_filesystem="${backupFilesystem}"
      repository="${backupRepository}"
      password_file="${backupPasswordFile}"
      unit="${backupUnit}"

      mounted_here=0
      backup_completed=0

      notify_user() {
        local urgency="$1"
        local title="$2"
        local body="$3"

        if [[ -n "''${DBUS_SESSION_BUS_ADDRESS:-}" ]]; then
          notify-send \
            --app-name="backup" \
            --urgency="$urgency" \
            "$title" \
            "$body" \
            || true
        fi
      }

      unmount_if_safe() {
        local active_state

        [[ "$mounted_here" -eq 1 ]] || return 0
        mountpoint --quiet "$mount_point" || return 0

        active_state="$(
          ${pkgs.systemd}/bin/systemctl show \
            --property=ActiveState \
            --value \
            "$unit" \
            2>/dev/null \
            || true
        )"

        case "$active_state" in
          active|activating|deactivating)
            printf \
              'Backup service is still %s; leaving %s mounted.\n' \
              "$active_state" \
              "$mount_point" \
              >&2
            return 1
            ;;
        esac

        printf 'Unmounting %s...\n' "$mount_point"

        if ! sudo ${pkgs.util-linux}/bin/umount "$mount_point"; then
          printf \
            'Could not unmount %s. Do not disconnect the drive yet.\n' \
            "$mount_point" \
            >&2
          return 1
        fi
      }

      on_exit() {
        exit_status=$?
        trap - EXIT

        if ! unmount_if_safe; then
          exit_status=1
        fi

        if [[ "$backup_completed" -eq 1 && "$exit_status" -eq 0 ]]; then
          notify_user \
            normal \
            "External backup complete" \
            "The backup drive was safely unmounted."
        elif [[ "$backup_completed" -eq 1 ]]; then
          notify_user \
            critical \
            "Backup complete, but cleanup failed" \
            "Check whether the external drive is still mounted before disconnecting it."
        else
          notify_user \
            critical \
            "External backup failed" \
            "Inspect the terminal and systemd journal before disconnecting the drive."
        fi

        exit "$exit_status"
      }

      trap on_exit EXIT
      trap 'exit 130' INT
      trap 'exit 143' TERM

      printf 'Authenticating with sudo...\n'
      sudo -v

      if mountpoint --quiet "$mount_point"; then
        printf '%s is already mounted; it will remain mounted afterward.\n' "$mount_point"
      else
        if [[ ! -e "/dev/disk/by-uuid/$expected_uuid" ]]; then
          printf \
            'The backup drive with UUID %s is not connected.\n' \
            "$expected_uuid" \
            >&2
          exit 1
        fi

        printf 'Mounting the external backup drive at %s...\n' "$mount_point"
        sudo ${pkgs.util-linux}/bin/mount "$mount_point"
        mounted_here=1
      fi

      actual_uuid="$(
        findmnt \
          --noheadings \
          --raw \
          --output UUID \
          --mountpoint "$mount_point"
      )"

      actual_filesystem="$(
        findmnt \
          --noheadings \
          --raw \
          --output FSTYPE \
          --mountpoint "$mount_point"
      )"

      if [[ "$actual_uuid" != "$expected_uuid" ]]; then
        printf \
          'Wrong filesystem mounted at %s: expected UUID %s, got %s.\n' \
          "$mount_point" \
          "$expected_uuid" \
          "$actual_uuid" \
          >&2
        exit 1
      fi

      if [[ "$actual_filesystem" != "$expected_filesystem" ]]; then
        printf \
          'Wrong filesystem type at %s: expected %s, got %s.\n' \
          "$mount_point" \
          "$expected_filesystem" \
          "$actual_filesystem" \
          >&2
        exit 1
      fi

      printf 'Drive verified: UUID=%s, filesystem=%s\n' \
        "$actual_uuid" \
        "$actual_filesystem"

      printf 'Starting the restic backup.\n'
      printf 'This terminal may remain quiet while the backup and repository check run.\n'
      printf 'Progress can be viewed from another terminal with:\n'
      printf '  sudo journalctl --follow --unit %s\n\n' "$unit"

      if ! sudo ${pkgs.systemd}/bin/systemctl start "$unit"; then
        printf '\nThe backup service failed. Recent log output follows:\n\n' >&2

        sudo ${pkgs.systemd}/bin/journalctl \
          --unit "$unit" \
          --lines 100 \
          --no-pager \
          || true

        exit 1
      fi

      backup_completed=1

      printf '\nBackup service completed successfully.\n'
      printf 'Latest repository snapshot:\n\n'

      sudo -v

      sudo ${pkgs.restic}/bin/restic \
        --repo "$repository" \
        --password-file "$password_file" \
        snapshots \
        --latest 1 \
        || printf 'The backup succeeded, but the latest snapshot could not be displayed.\n' >&2
    '';
  };
in {
  environment.systemPackages = [
    backupExternal
  ];

  fileSystems.${backupMount} = {
    device = "/dev/disk/by-uuid/${backupUuid}";
    fsType = backupFilesystem;

    options = [
      "noauto"
      "nofail"
      "noatime"
      "uid=1000"
      "gid=100"
      "umask=0077"
      "x-systemd.device-timeout=10s"
    ];
  };

  services.restic.backups.external = {
    repository = backupRepository;
    passwordFile = backupPasswordFile;

    paths = [
      "/home/nielsing"
      "/etc/NetworkManager/system-connections"
    ];

    exclude = [
      "/home/nielsing/.cache"
      "/home/nielsing/.local/share/Trash"
      "/home/nielsing/.android"
      "/home/nielsing/.npm"
      "/home/nielsing/.rustup"
      "/home/nielsing/.go/pkg"
      "/home/nielsing/.cargo/registry"
      "/home/nielsing/Android/Sdk"
      "/home/nielsing/.BurpSuite/burpbrowser"
      "/home/nielsing/.codex/cache"
      "/home/nielsing/.codex/packages"
      "/home/nielsing/.codex/tmp"
      "/home/nielsing/.codex/.tmp"
      "/home/nielsing/.config/Slack/Cache"
      "/home/nielsing/.config/Slack/Code Cache"
      "/home/nielsing/.config/Slack/GPUCache"
      "/home/nielsing/.config/discord/Cache"
      "/home/nielsing/.config/discord/Code Cache"
      "/home/nielsing/.config/discord/GPUCache"

      # Per-project build outputs.
      "**/node_modules"
      "**/target"
      "**/.venv"
      "**/__pycache__"
      "**/.ruff_cache"
    ];

    extraBackupArgs = [
      "--one-file-system"
      "--tag"
      "weekly-external"
    ];

    initialize = true;
    inhibitsSleep = true;

    # No automatic schedule.
    timerConfig = null;

    pruneOpts = [
      "--keep-last 8"
      "--keep-weekly 8"
      "--keep-monthly 12"
      "--keep-yearly 5"
    ];

    runCheck = true;
    checkOpts = [
      "--read-data-subset=5%"
    ];

    progressFps = 0.2;

    # Prevent initialization or backup onto the laptop when the drive
    # is missing or a different filesystem is mounted at this path.
    backupPrepareCommand = ''
      set -eu

      if ! ${pkgs.util-linux}/bin/mountpoint -q ${backupMount}; then
        echo "External backup drive is not mounted at ${backupMount}" >&2
        exit 1
      fi

      actual_uuid="$(
        ${pkgs.util-linux}/bin/findmnt \
          --noheadings \
          --output UUID \
          --target ${backupMount}
      )"

      if [ "$actual_uuid" != "${backupUuid}" ]; then
        echo "Wrong filesystem mounted at ${backupMount}: $actual_uuid" >&2
        exit 1
      fi
    '';
  };
}
