#!/bin/bash
# To samé jako `php-www-data.sh`, ale s aktivním Xdebug triggerem
# (xdebug.start_with_request=trigger v xdebug.ini, viz PhpStorm "Listen for PHP Debug Connections").
# Použití: `./scripts/xdebug-php-www-data.sh cli/joomla.php list extension`
set -euo pipefail
source "$(dirname "$0")/lib.sh"

docker exec "$EXEC_FLAGS" -u www-data -w /var/www/html -e XDEBUG_TRIGGER=1 "$CONTAINER" php "$@"
