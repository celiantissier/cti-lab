# Créer la VM sur Oracle Cloud

## 1. Compte

* Inscription sur cloud.oracle.com, offre Free Tier.
* **Région d'origine** choisie une fois pour toutes, elle ne peut plus être changée ensuite. Les instances Always Free ne peuvent être créées que dans cette région.
* Passage du compte en paiement à l'usage (Billing, Upgrade and Manage Payment). Les heures gratuites restent incluses, et la création d'instances ARM échoue moins souvent faute de capacité.
* Alerte de budget à 5 € (Billing and Cost Management, Budgets).

## 2. Clé SSH, sur le Mac

```bash
ssh-keygen -t ed25519 -f ~/.ssh/oracle_cti -C "cti-lab"
cat ~/.ssh/oracle_cti.pub   # à coller dans la console Oracle
```

## 3. Instance

Compute, Instances, Create instance.

| Paramètre | Valeur |
|---|---|
| Nom | vm-opencti |
| Image | Canonical Ubuntu 24.04 |
| Shape | Ampere, VM.Standard.A1.Flex, 4 OCPU, 24 Go |
| Réseau | nouveau VCN, sous-réseau public, adresse IPv4 publique attribuée |
| Clé SSH | coller le contenu de oracle_cti.pub |
| Volume de démarrage | 100 Go |

Si la création échoue avec « Out of capacity », réessayer plus tard ou changer de domaine de disponibilité.

## 4. Connexion

```bash
ssh -i ~/.ssh/oracle_cti ubuntu@<IP_PUBLIQUE>
```

Seul le port 22 est ouvert par défaut. On ne l'élargit pas, l'interface OpenCTI passe par le tunnel SSH.

## 5. Installation

```bash
sudo apt update && sudo apt install -y git
git clone https://github.com/celiantissier/cti-lab.git ~/cti-lab
bash ~/cti-lab/infra/bootstrap.sh
exit   # se reconnecter pour activer le groupe docker
```

Renseigner la clé OTX dans `/opt/opencti/docker/.env` (ligne `ALIENVAULT_API_KEY`), puis

```bash
bash ~/cti-lab/infra/start.sh
docker compose -f /opt/opencti/docker/docker-compose.yml logs -f opencti
```

## 6. Accès à l'interface, depuis le Mac

```bash
ssh -i ~/.ssh/oracle_cti -L 8080:localhost:8080 ubuntu@<IP_PUBLIQUE>
```

Puis http://localhost:8080 dans le navigateur. Identifiants dans le `.env` de la VM.

## 7. Fin de session

Arrêter l'instance depuis la console (Instance, Stop). Les heures gratuites se décomptent seulement quand elle tourne.
