#!/usr/bin/env bash
# Démarre uniquement les services utiles au labo. Le docker-compose officiel
# embarque aussi XTM One (assistant IA, avec sa propre base PostgreSQL), trop
# gourmand et inutile pour ce labo, il n'est donc pas lancé ici.
set -euo pipefail
cd /opt/opencti/docker

docker compose up -d --scale worker=1 \
  opencti worker \
  connector-mitre connector-opencti \
  connector-import-document connector-import-file-stix connector-export-file-stix \
  connector-alienvault connector-misp-feed

echo "Démarrage en cours. Le premier lancement prend plusieurs minutes."
echo "Suivi : docker compose logs -f opencti"
echo "Interface : http://localhost:8080 via le tunnel SSH"
