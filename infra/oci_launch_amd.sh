#!/usr/bin/env bash
# Crée la VM AMD (x86) qui héberge OpenCTI, sur les crédits de l'essai gratuit Oracle.
# À lancer dans Oracle Cloud Shell (Developer tools, Cloud Shell).
# Usage : bash oci_launch_amd.sh [OCPU] [MEMOIRE_GO]
# Par défaut 2 OCPU (soit 4 vCPU) et 16 Go.
set -uo pipefail

OCPUS="${1:-2}"
MEM="${2:-16}"
NAME="vm-opencti"
SHAPES=(VM.Standard.E4.Flex VM.Standard.E5.Flex VM.Standard.E3.Flex)
PUBKEY='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHBGHB3oLMF29KG9yO1thF4JkI2qiHDHPxtMVIXNMYlH cti-lab'

COMP="${OCI_TENANCY:?Variable OCI_TENANCY absente, lance ce script dans Cloud Shell}"
echo "$PUBKEY" > /tmp/cti_key.pub

# 1. Pas de doublon si une VM du même nom tourne déjà
EXISTING=$(oci compute instance list -c "$COMP" --display-name "$NAME" \
  --query "data[?\"lifecycle-state\"!='TERMINATED'].id | [0]" --raw-output 2>/dev/null)
if [ -n "$EXISTING" ] && [ "$EXISTING" != "null" ]; then
  echo "Une instance $NAME existe déjà ($EXISTING). Supprime-la ou change NAME."
  exit 1
fi

# 2. Domaine de disponibilité et sous-réseau public du réseau vcn-cti
AD=$(oci iam availability-domain list -c "$COMP" --query 'data[0].name' --raw-output)
SUBNET=$(oci network subnet list -c "$COMP" --all \
  --query "data[?contains(\"display-name\", 'public')].id | [0]" --raw-output)
if [ -z "$SUBNET" ] || [ "$SUBNET" = "null" ]; then
  echo "Aucun sous-réseau public trouvé. Vérifie que le réseau vcn-cti existe."
  exit 1
fi
echo "Domaine  $AD"
echo "Subnet   $SUBNET"

SHAPE_CFG=$(printf '{"ocpus": %s, "memoryInGBs": %s}' "$OCPUS" "$MEM")

# 3. Essai des formes AMD dans l'ordre
for SHAPE in "${SHAPES[@]}"; do
  IMAGE=$(oci compute image list -c "$COMP" --all \
    --operating-system "Canonical Ubuntu" --operating-system-version "24.04" \
    --shape "$SHAPE" --sort-by TIMECREATED --sort-order DESC \
    --query "data[?!contains(\"display-name\", 'Minimal') && !contains(\"display-name\", 'aarch64')].id | [0]" \
    --raw-output 2>/dev/null)
  if [ -z "$IMAGE" ] || [ "$IMAGE" = "null" ]; then
    echo "$SHAPE, pas d'image Ubuntu 24.04 compatible, forme suivante."
    continue
  fi

  echo
  echo "Tentative avec $SHAPE, $OCPUS OCPU, $MEM Go (création et démarrage, quelques minutes)"
  OUT=$(oci compute instance launch \
    --availability-domain "$AD" -c "$COMP" \
    --shape "$SHAPE" --shape-config "$SHAPE_CFG" \
    --image-id "$IMAGE" --subnet-id "$SUBNET" --assign-public-ip true \
    --boot-volume-size-in-gbs 100 \
    --display-name "$NAME" --ssh-authorized-keys-file /tmp/cti_key.pub \
    --wait-for-state RUNNING --max-wait-seconds 900 2>&1)

  ID=$(echo "$OUT" | grep -o 'ocid1\.instance[^" ,]*' | head -1)
  if [ -n "$ID" ]; then
    IP=$(oci compute instance list-vnics --instance-id "$ID" \
      --query 'data[0]."public-ip"' --raw-output)
    echo
    echo "Instance créée avec $SHAPE."
    echo "Adresse IP publique  $IP"
    echo "Connexion depuis le Mac"
    echo "  ssh -i ~/.ssh/oracle_cti ubuntu@$IP"
    exit 0
  fi

  if echo "$OUT" | grep -qiE "out of (host )?capacity|LimitExceeded|NotAuthorized|not available|QuotaExceeded"; then
    echo "$SHAPE indisponible pour ce compte ou sans capacité, forme suivante."
    echo "$OUT" | grep -iE "message" | head -2
    continue
  fi

  echo "Erreur inattendue :"
  echo "$OUT"
  exit 1
done

echo
echo "Aucune forme AMD n'a pu être créée. Copie les messages ci-dessus pour analyse."
exit 1
