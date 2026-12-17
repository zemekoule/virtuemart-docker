#!/bin/bash
# Společné pro skripty: zvolená instance (J z prostředí, jinak DEFAULT_J z .env) a odvozené názvy.
# Skripty ho načítají přes `source "$(dirname "$0")/lib.sh"`.

cd "$(dirname "${BASH_SOURCE[0]}")/.."

J="${J:-$(sed -n 's/^DEFAULT_J=//p' .env 2>/dev/null)}"
if [ -z "$J" ]; then
  echo "✗ není zvolená instance: J=<instance> nebo DEFAULT_J v .env"
  exit 1
fi
if [ ! -f "compose.$J.yml" ]; then
  echo "✗ neznámá instance '$J' (chybí compose.$J.yml)"
  exit 1
fi

CONTAINER="vm_$J"
DB_CONTAINER="vm_db"
DB_NAME="$(sed -nE "s/^ *JOOMLA_DB_NAME: *[\"']?([A-Za-z0-9_]+)[\"']? *$/\\1/p" "compose.$J.yml")"
if [ -z "$DB_NAME" ]; then
  echo "✗ v compose.$J.yml chybí platné JOOMLA_DB_NAME (písmena, číslice, podtržítko)"
  exit 1
fi
DOMAIN="$J.localhost"

EXEC_FLAGS=-i
if [ -t 0 ] && [ -t 1 ]; then
  EXEC_FLAGS=-it
fi

compose_instance() {
  docker compose -p "vm-$J" -f "compose.$J.yml" "$@"
}

require_running() {
  if ! docker ps --format '{{.Names}}' | grep -qx "$1"; then
    echo "✗ kontejner $1 neběží — spusť napřed: make up J=$J"
    exit 1
  fi
}
