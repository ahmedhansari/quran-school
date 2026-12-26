#!/usr/bin/env bash
# Usage: restore.sh <backup.dump.age> <target-database-url>
# Env: BACKUP_AGE_IDENTITY = path to the age private key file.
# Restores into an EXISTING, empty target database; never touches the source.
# Grants are not restored (--no-acl): a new server has no app_user or auth_lookup role yet. Starting the server
# (scripts/start-hosted.mjs, or `pnpm db:deploy && pnpm db:rls`) creates the roles and grants again.
set -euo pipefail
file="${1:?backup file}"; target="${2:?target database url}"
: "${BACKUP_AGE_IDENTITY:?}"
age -d -i "$BACKUP_AGE_IDENTITY" "$file" | pg_restore --no-owner --no-acl --exit-on-error --dbname="$target"
echo "restored $file"
