#!/bin/bash
# Spustí PHP CLI v kontejneru instance pod www-data. Argumenty se propustí.
# Použití: `./scripts/php-www-data.sh cli/joomla.php list extension`
#         `./scripts/php-www-data.sh -v`
set -euo pipefail
source "$(dirname "$0")/lib.sh"

docker exec "$EXEC_FLAGS" -u www-data -w /var/www/html "$CONTAINER" php "$@"
