#!/usr/bin/env bash
# Installation de Docker et d'OpenCTI sur la VM Ubuntu.
# À lancer sur la VM, après connexion SSH : bash bootstrap.sh
set -euo pipefail

echo "1. Installation de Docker"
if ! command -v docker >/dev/null; then
  curl -fsSL https://get.docker.com | sudo sh
  sudo usermod -aG docker "$USER"
fi

echo "2. Réglage noyau requis par Elasticsearch"
echo "vm.max_map_count=1048575" | sudo tee /etc/sysctl.d/99-elasticsearch.conf >/dev/null
sudo sysctl --system >/dev/null

echo "3. Récupération du dépôt officiel de déploiement OpenCTI"
sudo mkdir -p /opt/opencti && sudo chown "$USER" /opt/opencti
if [ ! -d /opt/opencti/docker ]; then
  git clone --depth 1 https://github.com/OpenCTI-Platform/docker.git /opt/opencti/docker
fi

echo "4. Génération du fichier .env avec des secrets aléatoires"
bash "$(dirname "$0")/generate_env.sh" /opt/opencti/docker

echo "5. Ajout du connecteur AlienVault OTX"
cp "$(dirname "$0")/docker-compose.override.yml" /opt/opencti/docker/

cat <<'EOF'

Installation terminée. Déconnecte-toi puis reconnecte-toi (pour le groupe docker), puis :

  bash ~/cti-lab/infra/start.sh

EOF
