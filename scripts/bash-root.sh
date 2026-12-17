#!/bin/bash
# Interaktivní bash v kontejneru instance pod rootem (apt-get, pecl, atd.).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

docker exec -it "$CONTAINER" bash
