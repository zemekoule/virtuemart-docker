#!/bin/bash
# MariaDB shell nad databází instance.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

docker exec -it "$DB_CONTAINER" mariadb -uroot -pasdf "$DB_NAME"
