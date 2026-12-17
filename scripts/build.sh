#!/bin/bash
# Re-buildne image instance podle Dockerfile. Užitečné po změnách v Dockerfile.
# Argumenty se propustí dál (např. `--no-cache`, `--pull`).
set -euo pipefail
source "$(dirname "$0")/lib.sh"

compose_instance build "$@"
