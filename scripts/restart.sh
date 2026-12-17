#!/bin/bash
# Restartuje kontejner instance. Užitečné po změnách v php.ini / xdebug.ini.
# Po změně compose.*.yml restart NESTAČÍ — použij ./scripts/up.sh, který kontejner recreate-ne.
set -euo pipefail
source "$(dirname "$0")/lib.sh"

compose_instance restart
