#!/usr/bin/env bash
# Daily encrypted backup: pg_dump (custom format) piped straight into `age`, so no plaintext touches disk.
# Env: BACKUP_DATABASE_URL (required), BACKUP_AGE_RECIPIENT (public key, required),
#      BACKUP_DIR (default ./backups), BACKUP_KEEP_DAYS (default 14).
# The private key is NOT stored on the server; see docs/backup.md.
set -euo pipefail
: "${BACKUP_DATABASE_URL:?}" "${BACKUP_AGE_RECIPIENT:?}"
dir="${BACKUP_DIR:-./backups}"; keep="${BACKUP_KEEP_DAYS:-14}"
mkdir -p "$dir"
name="quran-school-$(date -u +%Y%m%dT%H%M%SZ).dump.age"
tmp="$dir/.$name.part"
trap 'rm -f "$tmp"' EXIT
pg_dump --format=custom --no-owner --dbname="$BACKUP_DATABASE_URL" | age -r "$BACKUP_AGE_RECIPIENT" -o "$tmp"
mv "$tmp" "$dir/$name"
find "$dir" -maxdepth 1 -name 'quran-school-*.dump.age' -mtime "+$keep" -delete
echo "$dir/$name"
