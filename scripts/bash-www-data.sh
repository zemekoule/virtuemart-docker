#!/bin/bash
# Interaktivní bash v kontejneru instance pod uživatelem www-data
# (UID/GID sjednocené s hostem podle ENV_UID/ENV_GID v .env).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

docker exec -it -u www-data "$CONTAINER" bash
