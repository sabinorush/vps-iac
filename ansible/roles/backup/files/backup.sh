#!/bin/bash
# Backup noturno: dump do Postgres + /srv/data, enviado ao R2 pelo restic.
# Ao terminar, avisa o Gatus; se o aviso não chegar em 25h, o Gatus alerta no Discord.
set -euo pipefail
set -a; source /etc/restic.env; set +a

report() {
  curl -fsS -m 10 -X POST -H "Authorization: Bearer $GATUS_BACKUP_TOKEN" \
    "http://127.0.0.1:8080/api/v1/endpoints/backups_restic/external?success=$1&error=$2" || true
}
trap 'report false "falhou-na-linha-$LINENO"' ERR

mkdir -p /srv/backup
docker exec postgres pg_dumpall -U postgres | gzip > /srv/backup/postgres.sql.gz.tmp
mv /srv/backup/postgres.sql.gz.tmp /srv/backup/postgres.sql.gz

restic cat config > /dev/null 2>&1 || restic init
restic backup --tag noturno /srv/backup /srv/data --exclude /srv/data/db/postgres
restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune

report true ""
