#!/bin/bash
# collect-envs.sh
# Collects all .env files from docker stacks into a dedicated backup staging
# directory while preserving the parent directory structure. The staging
# directory is then backed up (and encrypted) by docker-volume-backup.
#
# Environment variables:
#   SERVER_CONFIG_DIR     Root directory to search for .env files
#                         (default: /home/bdm/server/docker)
#   ENV_BACKUP_DIR        Staging directory for collected .env files
#                         (default: <script_dir>/../.tmp/env-backups)
#   ENV_BACKUP_EXCLUDE_DIRS  Colon-separated list of directory names to skip
#                         (default: backups:.tmp:.git)
#   ENV_BACKUP_OWNER_UID  Owner UID for created files/directories
#                         (default: 1000)
#   ENV_BACKUP_OWNER_GID  Owner GID for created files/directories
#                         (default: 1000)

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SERVER_CONFIG_DIR="${SERVER_CONFIG_DIR:-/home/bdm/server/docker}"
ENV_BACKUP_DIR="${ENV_BACKUP_DIR:-${SCRIPT_DIR}/../.tmp/env-backups}"
ENV_BACKUP_EXCLUDE_DIRS="${ENV_BACKUP_EXCLUDE_DIRS:-backups:.tmp:.git}"
ENV_BACKUP_OWNER_UID="${ENV_BACKUP_OWNER_UID:-1000}"
ENV_BACKUP_OWNER_GID="${ENV_BACKUP_OWNER_GID:-1000}"

# Build find exclusions from colon-separated list
find_excludes=()
IFS=':' read -ra EXCLUDE_DIRECTORIES <<< "$ENV_BACKUP_EXCLUDE_DIRS"
for dir in "${EXCLUDE_DIRECTORIES[@]}"; do
    dir="${dir%/}"
    [[ -z "$dir" ]] && continue
    find_excludes+=("-not" "-path" "*/${dir}/*")
done

# Security: restrict access to staging dir while it contains plain-text secrets
mkdir -p "$ENV_BACKUP_DIR"
chmod 700 "$ENV_BACKUP_DIR"
chown "${ENV_BACKUP_OWNER_UID}:${ENV_BACKUP_OWNER_GID}" "$ENV_BACKUP_DIR" 2>/dev/null || true

# Clean previous run to avoid stale files
find "$ENV_BACKUP_DIR" -mindepth 1 -delete

# Copy every .env file while preserving relative directory structure.
cd "$SERVER_CONFIG_DIR"
while IFS= read -r -d '' file; do
    rel_path="${file#./}"
    target="$ENV_BACKUP_DIR/$rel_path"
    mkdir -p "$(dirname "$target")"
    cp -a "$file" "$target"
done < <(find . -type f -name '.env' "${find_excludes[@]}" -print0)

chmod -R 700 "$ENV_BACKUP_DIR"
chown -R "${ENV_BACKUP_OWNER_UID}:${ENV_BACKUP_OWNER_GID}" "$ENV_BACKUP_DIR" 2>/dev/null || true
