#!/usr/bin/env bash
# Crée la VM Ampere A1 en réessayant automatiquement tant qu'Oracle répond
# « Out of capacity ». À lancer dans Oracle Cloud Shell (icône >_ en haut de la console).
# Usage : bash oci_retry_launch.sh [OCPU] [MEMOIRE_GO]
set -uo pipefail

OCPUS="${1:-4}"
MEM="${2:-24}"
NAME="vm-opencti"
WAIT=60
PUBKEY='ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHBGHB3oLMF29KG9yO1thF4JkI2qiHDHPxtMVIXNMYlH cti-lab'

COMP="${OCI_TENANCY:?Variable OCI_TENANCY absente, lance ce script dans Cloud Shell}"

echo "$PUBKEY" > /tmp/cti_key.pub

AD=$(oci iam availability-domain list -c "$COMP" --query 'data[0].name' --raw-output)
SUBNET=$(oci network subnet list -c "$COMP" --all \
  --query "data[?contains(\"display-name\", 'public')].id | [0]" --raw-output)
IMAGE=$(oci compute image list -c "$COMP" --all \
  --operating-system "Canonical Ubuntu" --operating-system-version "24.04" \
  --shape VM.Standard.A1.Flex --sort-by TIMECREATED --sort-order DESC \
  --query "data[?!contains(\"display-name\", 'Minimal')].id | [0]" --raw-output)

echo "Domaine   $AD"
echo "Subnet    $SUBNET"
echo "Image     $IMAGE"
echo "Taille    $OCPUS OCPU, $MEM Go"
if [ -z "$SUBNET" ] || [ "$SUBNET" = "null" ] || [ -z "$IMAGE" ] || [ "$IMAGE" = "null" ]; then
  echo "Subnet public ou image Ubuntu introuvable, vérifie que le réseau vcn-cti existe."
  exit 1
fi

SHAPE_CFG=$(printf '{"ocpus": %s, "memoryInGBs": %s}' "$OCPUS" "$MEM")

n=0
while true; do
  n=$((n + 1))
  echo "[$(date +%H:%M:%S)] Tentative $n"
  OUT=$(oci compute instance launch \
    --availability-domain "$AD" -c "$COMP" \
    --shape VM.Standard.A1.Flex --shape-config "$SHAPE_CFG" \
    --image-id "$IMAGE" --subnet-id "$SUBNET" --assign-public-ip true \
    --boot-volume-size-in-gbs 100 \
    --display-name "$NAME" --ssh-authorized-keys-file /tmp/cti_key.pub 2>&1)
  if echo "$OUT" | grep -q '"lifecycle-state"'; then
    echo "Instance créée. Elle sera en état Running dans une à deux minutes."
    echo "Adresse IP publique visible dans Compute, Instances, $NAME."
    break
  elif echo "$OUT" | grep -qi "out of host capacity\|out of capacity"; then
    echo "Pas de capacité, nouvel essai dans $WAIT secondes."
    sleep "$WAIT"
  else
    echo "Erreur inattendue, arrêt du script :"
    echo "$OUT"
    exit 1
  fi
done
