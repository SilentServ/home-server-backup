#!/bin/bash
# Is the newest backup recent, and does it actually open? Run it after backup.sh, or on its own.
# Exits 0 when all is well and 1 when something needs your attention, so a monitor or cron can act on it.
#
#   bash check-backup.sh                   checks /home/you/backups
#   bash check-backup.sh /path/to/backups  checks another folder
#   bash check-backup.sh /path --restore   also unpacks it into a temporary folder and lists what's inside
set -uo pipefail

BACKUPS="${1:-/home/you/backups}"
MAX_AGE_HOURS=26   # a nightly backup older than this means last night's run didn't happen
MIN_SIZE_KB=1024   # smaller than this is suspicious for a whole server

problem() { echo "PROBLEM: $*"; exit 1; }

latest=$(ls -1t "$BACKUPS"/backup-*.tar.gz 2>/dev/null | head -1)
[ -n "$latest" ] || problem "no backups found in $BACKUPS"

age_h=$(( ( $(date +%s) - $(stat -c %Y "$latest") ) / 3600 ))
size_kb=$(( $(stat -c %s "$latest") / 1024 ))
echo "Newest backup: $(basename "$latest"), ${age_h} hours old, $(du -h "$latest" | cut -f1)"

[ "$age_h" -le "$MAX_AGE_HOURS" ] || problem "the newest backup is ${age_h} hours old"
[ "$size_kb" -ge "$MIN_SIZE_KB" ] || problem "the newest backup is only ${size_kb} KB"

# Read the whole file: a damaged or cut-off archive fails here
files=$(tar -tzf "$latest" 2>/dev/null | wc -l) && [ "$files" -gt 0 ] || problem "$(basename "$latest") does not open"
echo "It opens: $files files and folders inside."

if [ "${2:-}" = --restore ]; then
  dir=$(mktemp -d)
  trap 'rm -rf "$dir"' EXIT
  tar -xzf "$latest" -C "$dir" || problem "unpacking failed"
  echo "Unpacked into a temporary folder. Top level:"
  ls -la "$dir" | tail -n +2
  echo "(the temporary folder is deleted when this script ends)"
fi
echo "OK"
