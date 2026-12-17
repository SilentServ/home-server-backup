#!/bin/bash
# Nightly backup for a home server: one compressed copy, kept for a set number of days,
# then copied to another computer. From https://silentserv.com/guides/backups
#
# Change the settings below, run it once by hand (bash backup.sh), then schedule it:
#   crontab -e   →   0 3 * * * bash /home/you/backup.sh >> /home/you/backup.log 2>&1
set -euo pipefail

SOURCE="/home/you/docker"                  # what to back up
BACKUPS="/home/you/backups"                # where backups are kept on this computer
OTHER="you@other-computer:server-backups/" # the second computer (leave empty to skip)
KEEP_DAYS=14                               # how many days of backups to keep here
STOP_DOCKER=no                             # yes: stop Docker Compose apps while copying, so databases are consistent

NAME="backup-$(date +%F_%H%M).tar.gz"
mkdir -p "$BACKUPS"

if [ "$STOP_DOCKER" = yes ]; then
  # start the apps again when the script ends, even if something fails
  trap 'docker compose --project-directory "$SOURCE" start' EXIT
  docker compose --project-directory "$SOURCE" stop
fi

# Write to a temporary name first, so a half-finished backup never looks complete
tar -czf "$BACKUPS/$NAME.part" -C "$SOURCE" .
mv "$BACKUPS/$NAME.part" "$BACKUPS/$NAME"

# Remove old backups (and any leftover half-finished ones) from this computer
find "$BACKUPS" -maxdepth 1 -name 'backup-*.tar.gz' -mtime +"$KEEP_DAYS" -delete
find "$BACKUPS" -maxdepth 1 -name 'backup-*.tar.gz.part' -mmin +600 -delete

# Copy to the other computer
if [ -n "$OTHER" ]; then
  rsync -a --include='backup-*.tar.gz' --exclude='*' "$BACKUPS/" "$OTHER"
fi

echo "$(date '+%F %T') Backup finished: $NAME ($(du -h "$BACKUPS/$NAME" | cut -f1))"
