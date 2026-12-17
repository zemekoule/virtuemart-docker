#!/bin/bash
# Obnoví databázi instance v běžícím kontejneru vm_db ze snapshotu ./db-snapshots/<instance>/<name>.sql.
# Drop staré DB → import dumpu (ten obsahuje CREATE DATABASE + USE díky --databases v dumpu).
# Pozn.: Joomla kontejner se nezastavuje — connection pool se znovu naváže při dalším requestu.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

NAME="${1:-}"
if [ -z "$NAME" ]; then
  echo "Usage: ./scripts/db-restore.sh <name>"
  echo
  echo "Obnoví databázi '$DB_NAME' (instance $J) z ./db-snapshots/$J/<name>.sql"
  if compgen -G "./db-snapshots/$J/*.sql" >/dev/null; then
    echo
    echo "Dostupné snapshoty:"
    for f in ./db-snapshots/"$J"/*.sql; do
      printf "  %-30s %s\n" "$(basename "$f" .sql)" "$(du -h "$f" | cut -f1)"
    done
  else
    echo
    echo "Žádné snapshoty v ./db-snapshots/$J/. Vytvoř napřed přes ./scripts/db-snapshot.sh"
  fi
  exit 1
fi

IN="./db-snapshots/$J/${NAME}.sql"
if [[ "$NAME" == */* ]] || [ ! -f "$IN" ]; then
  echo "Snapshot '${NAME}' nenalezen (${IN})"
  exit 1
fi
# Dump nese vlastní CREATE DATABASE + USE — snapshot jiné instance by přepsal její databázi.
if ! grep -q "^USE \`$DB_NAME\`;" "$IN"; then
  echo "Snapshot ${IN} nepatří databázi '$DB_NAME' (instance $J) — obnovu ruším."
  exit 1
fi

read -r -p "Tohle nahradí celou databázi '$DB_NAME' obsahem z ${IN}. Pokračovat? [y/N] " ans
case "$ans" in
  y|Y|yes) ;;
  *) echo "Zrušeno."; exit 0 ;;
esac

echo "Drop staré DB..."
docker exec "$DB_CONTAINER" mariadb -uroot -pasdf -e "DROP DATABASE IF EXISTS \`$DB_NAME\`;"

echo "Importuju ${IN}..."
docker exec -i "$DB_CONTAINER" mariadb -uroot -pasdf < "$IN"

echo "Hotovo."