#!/bin/bash
# Vytvoří dump databáze instance z běžícího kontejneru vm_db do ./db-snapshots/<instance>/<name>.sql
# Dump obsahuje CREATE DATABASE i USE (díky --databases), takže db-restore.sh stačí
# jen dropnout starou DB a obsah importovat.
set -euo pipefail

source "$(dirname "$0")/lib.sh"

NAME="${1:-}"
if [ -z "$NAME" ]; then
  echo "Usage: ./scripts/db-snapshot.sh <name>"
  echo
  echo "Vytvoří dump databáze '$DB_NAME' (instance $J) do ./db-snapshots/$J/<name>.sql"
  if compgen -G "./db-snapshots/$J/*.sql" >/dev/null; then
    echo
    echo "Existující snapshoty:"
    for f in ./db-snapshots/"$J"/*.sql; do
      printf "  %-30s %s\n" "$(basename "$f" .sql)" "$(du -h "$f" | cut -f1)"
    done
  fi
  exit 1
fi

if [[ "$NAME" == */* ]]; then
  echo "Název snapshotu nesmí obsahovat '/'."
  exit 1
fi

mkdir -p "./db-snapshots/$J"
OUT="./db-snapshots/$J/${NAME}.sql"

if [ -f "$OUT" ]; then
  read -r -p "Soubor ${OUT} už existuje — přepsat? [y/N] " ans
  case "$ans" in
    y|Y|yes) ;;
    *) echo "Zrušeno."; exit 1 ;;
  esac
fi

TMP="${OUT}.tmp"
echo "Dumpuju '$DB_NAME' do ${OUT}..."
docker exec "$DB_CONTAINER" mariadb-dump \
  -uroot -pasdf \
  --single-transaction \
  --routines --triggers --events \
  --databases "$DB_NAME" \
  > "$TMP"
mv "$TMP" "$OUT"

echo "Hotovo. Velikost: $(du -h "$OUT" | cut -f1)"