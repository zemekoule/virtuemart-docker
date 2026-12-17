#!/bin/bash
# Nahodí jednu instanci: sdílené služby (devshared) → MariaDB → kontejner instance.
# Instance = J z prostředí, jinak DEFAULT_J z .env (např. `J=j6 ./scripts/up.sh`).
set -euo pipefail

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo "Soubor .env neexistuje, vytvářím z .env.example."
  echo "Zkontroluj a uprav ENV_UID / ENV_GID podle svého hosta (id -u / id -g)."
  cp .env.example .env
fi

source scripts/lib.sh

if [ -f src/configuration.php ]; then
  echo "✗ v src/ je Joomla ze single-verze stacku — přesuň ji napřed do instance j5"
  echo "  (README, sekce 'Přechod ze single-verze stacku')."
  exit 1
fi

if [ ! -f "$HOME/.dev-certs/virtuemart-docker.pem" ]; then
  echo "✗ chybí HTTPS certifikát — vytvoř ho: make certs"
  exit 1
fi

echo "▸ sdílené služby (Traefik, Adminer, Mailpit; projekt devshared)"
docker compose -p devshared -f compose-shared.yml up -d

echo "▸ MariaDB (vm_db)"
docker compose up -d mysql

echo "▸ instance $J"
mkdir -p "src/$J"
compose_instance up -d

echo "Hotovo: https://$DOMAIN  (admin: https://$DOMAIN/administrator)"
echo "První start instaluje Joomlu — chvíli trvá, průběh: make logs J=$J"
