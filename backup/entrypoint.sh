#!/usr/bin/env bash
set -Eeuo pipefail

source /usr/local/bin/lib/logging.sh

require_env() {
  local name="$1"
  if [[ -z "${!name:-}" ]]; then
    err "Missing required environment variable: $name"
    exit 1
  fi
}

pgpass_field() {
  local field="$1"
  field="${field//\\/\\\\}"
  field="${field//:/\\:}"
  printf '%s' "$field"
}

log "===# Backup container starting #==="

require_env PGBAK_AGE_RECIPIENT
require_env PGBAK_DB_HOST
require_env PGBAK_DB_PASSWORD
require_env PGBAK_DB_NAME

cron_schedule="${PGBAK_CRON_SCHEDULE:-0 */6 * * *}"

if [[ ! -d /backups ]]; then
  err "Output directory missing, exiting"
  exit 1
fi

if [[ ! -f /etc/crontab ]]; then
  log "Generating crontab"
  printf '%s %s\n' "${cron_schedule}" "/usr/local/bin/backup.sh" > /home/pgbak/crontab
fi

touch /home/pgbak/.pgpass
chmod 600 /home/pgbak/.pgpass
printf '%s:%s:%s:%s:%s\n' \
  "$(pgpass_field "$PGBAK_DB_HOST")" \
  "$(pgpass_field "${PGBAK_DB_PORT:-5432}")" \
  "$(pgpass_field "$PGBAK_DB_NAME")" \
  "$(pgpass_field "${PGBAK_DB_USER:-postgres}")" \
  "$(pgpass_field "$PGBAK_DB_PASSWORD")" > /home/pgbak/.pgpass

printf '[pgbackup]\nhost=%s\nport=%s\ndbname=%s\nuser=%s\npassfile=%s' \
  "${PGBAK_DB_HOST}" "${PGBAK_DB_PORT:-5432}" "${PGBAK_DB_NAME}" \
  "${PGBAK_DB_USER:-postgres}" "/home/pgbak/.pgpass" > /home/pgbak/.pg_service.conf

log "Output location mounted"
log "Schedule: ${cron_schedule}"
log "PostgreSQL client version: $(pg_dump --version | awk '{print $3}')"
log "PostgreSQL server version: $(psql --no-password --dbname='service=pgbackup' -Atc 'SHOW server_version;')"
log "AGE recipient: ${PGBAK_AGE_RECIPIENT:0:16}"

exec /usr/local/bin/supercronic -split-logs /home/pgbak/crontab