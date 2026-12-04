#!/usr/bin/env bash
# Crée le .env d'OpenCTI à partir du .env.sample officiel, en remplaçant
# chaque secret par une valeur aléatoire. Le .env ne doit jamais être versionné.
set -euo pipefail

DIR="${1:-/opt/opencti/docker}"
cd "$DIR"

if [ -f .env ]; then
  echo ".env existe déjà dans $DIR, rien n'est écrasé."
  exit 0
fi

cp .env.sample .env
rnd() { openssl rand -hex 16; }

set_var() { sed -i "s|^$1=.*|$1=$2|" .env; }

set_var MINIO_ROOT_PASSWORD "$(rnd)"
set_var RABBITMQ_DEFAULT_PASS "$(rnd)"
set_var OPENSEARCH_ADMIN_PASSWORD "$(rnd)"
set_var ELASTIC_MEMORY_SIZE "4G"
set_var PLATFORM_REGISTRATION_TOKEN "$(openssl rand -hex 32)"
set_var OPENCTI_ADMIN_EMAIL "admin@cti-lab.local"
set_var OPENCTI_ADMIN_PASSWORD "$(rnd)"
set_var OPENCTI_ADMIN_TOKEN "$(cat /proc/sys/kernel/random/uuid)"
set_var OPENCTI_HEALTHCHECK_ACCESS_KEY "$(rnd)"
set_var OPENCTI_ENCRYPTION_KEY "$(openssl rand -base64 32)"

# Variables propres à ce labo
{
  echo ""
  echo "# CTI LAB"
  echo "CONNECTOR_ALIENVAULT_ID=$(cat /proc/sys/kernel/random/uuid)"
  echo "ALIENVAULT_API_KEY=ChangeMe"
  echo "ALIENVAULT_PULSE_START_TIMESTAMP=$(date -u -d '30 days ago' +%Y-%m-%dT00:00:00Z)"
  echo "CONNECTOR_MISP_FEED_ID=$(cat /proc/sys/kernel/random/uuid)"
  echo "# Jeton du compte de service des connecteurs, à renseigner avec set_connectors_token.sh"
  echo "CONNECTORS_TOKEN="
} >> .env

chmod 600 .env
echo ".env créé. Identifiants de connexion à l'interface :"
grep -E "^OPENCTI_ADMIN_(EMAIL|PASSWORD)=" .env
echo "Pense à remplacer ALIENVAULT_API_KEY par ta clé OTX (otx.alienvault.com, Settings, API key)."
