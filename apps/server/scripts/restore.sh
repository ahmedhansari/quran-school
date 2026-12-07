#!/usr/bin/env bash
# Usage: restore.sh <backup.dump.age> <target-database-url>
# Env: BACKUP_AGE_IDENTITY = path to the age private key file.
# Restores into an EXISTING, empty target database; never touches the source.
set -euo pipefail
file="${1:?backup file}"; target="${2:?target database url}"
: "${BACKUP_AGE_IDENTITY:?}"
age -d -i "$BACKUP_AGE_IDENTITY" "$file" | pg_restore --no-owner --exit-on-error --dbname="$target"
echo "restored $file"
