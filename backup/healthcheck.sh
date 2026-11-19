#!/usr/bin/env bash
set -Eeuo pipefail

psql --no-password --dbname='service=pgbackup' --set=ON_ERROR_STOP=1 -Atc 'SELECT 1;' > /dev/null