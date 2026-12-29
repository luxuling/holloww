#!/usr/bin/env bash
set -euo pipefail
umask 077

app_dir="${APP_DIR:-/apps/holloww}"
backup_dir="$app_dir/backups"
file="$backup_dir/$(date +%F_%H-%M).dump"

DATABASE_URL=$(grep '^DATABASE_URL=' "$app_dir/.env" | cut -d= -f2-)
export DATABASE_URL

mkdir -p "$backup_dir"
podman run --rm --memory 256m --env DATABASE_URL docker.io/library/postgres:18 \
  sh -c 'pg_dump --format=custom --no-owner --no-privileges "$DATABASE_URL"' > "$file.partial"
mv "$file.partial" "$file"

find "$backup_dir" -type f -mtime +14 -delete
