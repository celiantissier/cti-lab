#!/usr/bin/env bash
# Enregistre le jeton du compte de service des connecteurs dans le .env,
# ajoute l'identifiant du connecteur MISP s'il manque, met à jour la
# configuration et redémarre les connecteurs.
# Usage : bash set_connectors_token.sh <JETON_DU_COMPTE_DE_SERVICE>
set -euo pipefail

TOKEN="${1:?Indique le jeton du compte de service en argument}"
DIR=/opt/opencti/docker
ENV="$DIR/.env"
HERE="$(cd "$(dirname "$0")" && pwd)"

grep -q '^ALIENVAULT_PULSE_START_TIMESTAMP=' "$ENV" || \
  echo "ALIENVAULT_PULSE_START_TIMESTAMP=$(date -u -d '30 days ago' +%Y-%m-%dT00:00:00Z)" >> "$ENV"

grep -q '^CONNECTOR_MISP_FEED_ID=' "$ENV" || \
  echo "CONNECTOR_MISP_FEED_ID=$(cat /proc/sys/kernel/random/uuid)" >> "$ENV"

if grep -q '^CONNECTORS_TOKEN=' "$ENV"; then
  sed -i "s|^CONNECTORS_TOKEN=.*|CONNECTORS_TOKEN=$TOKEN|" "$ENV"
else
  echo "CONNECTORS_TOKEN=$TOKEN" >> "$ENV"
fi

cp "$HERE/docker-compose.override.yml" "$DIR/"
bash "$HERE/start.sh"
echo "Connecteurs relancés avec le compte de service."
