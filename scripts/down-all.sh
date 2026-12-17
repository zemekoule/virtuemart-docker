#!/bin/bash
# Zastaví a odstraní kontejnery všech instancí a MariaDB. Data v ./db a ./src zůstávají
# (bind mounty na hostu). Sdílené služby (devshared) nechává běžet — používají je i jiné stacky.
set -euo pipefail

cd "$(dirname "$0")/.."

for f in compose.*.yml; do
  [ "$f" = "compose.base-joomla.yml" ] && continue
  j="${f#compose.}"
  j="${j%.yml}"
  docker compose -p "vm-$j" -f "$f" down
done
docker compose down
