#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
marker="# asp-shipping-db-backup"
command -v crontab >/dev/null || { echo "crontab is required" >&2; exit 1; }

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT
(crontab -l 2>/dev/null || true) | awk -v marker="$marker" 'index($0, marker) == 0' > "$tmp"
printf '%s\n' "0 2 * * * mkdir -p '$root/backups' && cd '$root' && /bin/bash scripts/backup-db.sh >> '$root/backups/backup.log' 2>&1 $marker" >> "$tmp"
crontab "$tmp"

echo "Installed daily database backup at 02:00 VPS local time."
echo "Review with: crontab -l"
