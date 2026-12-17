#!/bin/bash
# Zazipuje a nainstaluje modul Packeta do běžící Joomly přes joomla.php CLI.
set -euo pipefail

SCRIPT_DIR="$(dirname "$0")"
source "${SCRIPT_DIR}/lib.sh"

ZIP="packeta.zip"
TMP_IN_CONTAINER="/tmp/packeta.zip"

"${SCRIPT_DIR}/pack-module.sh"

require_running "$CONTAINER"

echo "Kopíruju ${ZIP} do kontejneru..."
docker cp "$ZIP" "$CONTAINER:${TMP_IN_CONTAINER}"

echo "Spouštím Joomla CLI install..."
docker exec -u www-data -w /var/www/html "$CONTAINER" php cli/joomla.php extension:install --path "$TMP_IN_CONTAINER"

echo "Úklid /tmp v kontejneru..."
docker exec "$CONTAINER" rm -f "$TMP_IN_CONTAINER"

echo "Hotovo. Plugin zkontroluj v adminu: Extensions → Plugins, filter 'vmshipment'."