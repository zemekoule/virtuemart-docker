#!/bin/bash
# Smaže runtime state jedné instance. Po jeho běhu stačí `make up J=<instance>` a Joomla
# naběhne od nuly stejně, jako při úplně prvním spuštění.
#
# Smaže:
#   - kontejner instance
#   - obsah ./src/<instance>/  — Joomla install
#   - databázi instance        — vč. VirtueMart sample dat
#   - ./packeta.zip            — build artefakt z pack-module.sh
#   - volitelně: Docker image instance (flag --with-image) — pro rebuild od Dockerfile dál
#
# Zachová: ostatní instance, .env, db-snapshots/, modules/packeta/.
set -euo pipefail

WITH_IMAGE=0
for arg in "$@"; do
  case "$arg" in
    --with-image) WITH_IMAGE=1 ;;
    -h|--help)
      echo "Použití: J=<instance> ./scripts/reset-env.sh [--with-image]"
      echo
      echo "Smaže runtime state jedné instance (kontejner, src/<instance>/, její databázi,"
      echo "packeta.zip). Po jeho běhu stačí pustit ./scripts/up.sh a Joomla naběhne od nuly."
      echo "Zachovává: ostatní instance, .env, db-snapshots/, modules/packeta/."
      echo
      echo "  --with-image    smazat i Docker image instance, další build proběhne od Dockerfile dál"
      exit 0
      ;;
    *) echo "Neznámý argument: $arg"; echo "Použití: J=<instance> ./scripts/reset-env.sh [--with-image]"; exit 1 ;;
  esac
done

source "$(dirname "$0")/lib.sh"
require_running "$DB_CONTAINER"

IMAGE="vm-$J-joomla"

echo "Tohle smaže runtime state instance $J:"
echo "  - kontejner $CONTAINER"
echo "  - obsah ./src/$J/   (Joomla install)"
echo "  - databázi $DB_NAME (VEŠKERÁ data, vč. VirtueMart sample dat)"
echo "  - ./packeta.zip     (pokud existuje)"
if [ "$WITH_IMAGE" -eq 1 ]; then
  echo "  - Docker image $IMAGE"
fi
echo
echo "Zachová: ostatní instance, .env, db-snapshots/, modules/packeta/."
echo
read -r -p "Pokračovat? [y/N] " ans
case "$ans" in
  y|Y|yes) ;;
  *) echo "Zrušeno."; exit 0 ;;
esac

echo "Zastavuji kontejner..."
compose_instance down

echo "Mažu runtime state..."
rm -rf "src/$J"
mkdir -p "src/$J"
docker exec "$DB_CONTAINER" mariadb -uroot -pasdf -e "DROP DATABASE IF EXISTS \`$DB_NAME\`;"
rm -f packeta.zip

if [ "$WITH_IMAGE" -eq 1 ]; then
  echo "Mažu Docker image..."
  docker image rm "$IMAGE" 2>/dev/null || echo "(image neexistuje, OK)"
fi

echo
echo "Hotovo. Instance $J je čistá. Další krok: make up J=$J"
echo "Pak pokračuj podle README, sekce 'Rychlý start' od instalace VirtueMartu."
