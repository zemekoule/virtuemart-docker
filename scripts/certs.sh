#!/bin/bash
# HTTPS certifikát pro všechny instance (mkcert) + jeho registrace pro sdílený Traefik.
# Leží mimo repo (~/.dev-certs), protože Traefik je sdílený se sousedními stacky; soubory
# jsou pojmenované po stacku, aby si každý stack přidal vlastní cert bez přepsání.
set -euo pipefail

cd "$(dirname "$0")/.."

DIR="$HOME/.dev-certs"
NAME=virtuemart-docker

command -v mkcert >/dev/null || { echo "✗ chybí mkcert: brew install mkcert && mkcert -install"; exit 1; }

domains=()
for f in compose.*.yml; do
  [ "$f" = "compose.base-joomla.yml" ] && continue
  j="${f#compose.}"
  domains+=("${j%.yml}.localhost")
done

mkdir -p "$DIR"
mkcert -cert-file "$DIR/$NAME.pem" -key-file "$DIR/$NAME-key.pem" "${domains[@]}"

cat > "$DIR/$NAME.yml" <<YML
tls:
  certificates:
    - certFile: /certs/$NAME.pem
      keyFile: /certs/$NAME-key.pem
YML

echo "✅ cert pro: ${domains[*]} → $DIR (Traefik ho načte sám, bez restartu)"
