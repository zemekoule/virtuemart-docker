#!/bin/bash
set -e

cd "$(dirname "$0")/.."

if [ ! -f .env ]; then
  echo "Soubor .env neexistuje, vytvářím z .env.example."
  echo "Zkontroluj a uprav ENV_UID / ENV_GID podle svého hosta (id -u / id -g)."
  cp .env.example .env
fi

if [ ! -f certs/localhost.pem ] || [ ! -f certs/localhost-key.pem ]; then
  echo "Chybí HTTPS certifikát v ./certs/. Vytvoř ho přes 'make certs' (návod v README, sekce Certifikát pro HTTPS)."
  exit 1
fi

docker compose up -d
