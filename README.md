# CTI Lab

Plateforme personnelle de Cyber Threat Intelligence construite sur OpenCTI. Elle sert à collecter des flux de menace ouverts, à modéliser des acteurs et leurs techniques selon MITRE ATT&CK, et à produire des fiches d'analyse.

## Architecture

```
Mac (navigateur)  ──tunnel SSH──>  VM Oracle Cloud, Ubuntu 24.04 (AMD 4 vCPU 16 Go, ou ARM)
                                     └─ Docker
                                         ├─ OpenCTI (plateforme et worker)
                                         ├─ Elasticsearch, Redis, RabbitMQ, MinIO
                                         └─ Connecteurs
                                              ├─ MITRE ATT&CK (matrice, groupes, techniques)
                                              ├─ AlienVault OTX (pulses communautaires)
                                              ├─ MISP Feed, flux OSINT du CIRCL
                                              └─ Import de documents (rapports PDF, STIX)
```

L'interface n'est jamais exposée sur Internet. Seul le port SSH est ouvert, avec authentification par clé uniquement, et on accède à OpenCTI par un tunnel SSH. Les connecteurs utilisent un compte de service dédié plutôt que le compte administrateur.

## Pourquoi une VM et pas mon poste

OpenCTI et Elasticsearch demandent au moins 8 Go de RAM, 16 Go recommandés. Mon poste en a 8. La VM tourne sur Oracle Cloud (crédits de l'essai gratuit) et elle est arrêtée entre deux sessions. Le choix d'Oracle après un essai sur Azure est expliqué dans `docs/journal.md`.

## Déploiement

La procédure complète est dans `docs/oracle_setup.md`. En résumé

```bash
# Sur la VM
git clone https://github.com/celiantissier/cti-lab.git ~/cti-lab
bash ~/cti-lab/infra/bootstrap.sh
# renseigner ALIENVAULT_API_KEY dans /opt/opencti/docker/.env
bash ~/cti-lab/infra/start.sh

# Depuis le Mac
ssh -i ~/.ssh/oracle_cti -L 8080:localhost:8080 ubuntu@<IP>   # puis http://localhost:8080
```

Les secrets sont générés sur la VM par `infra/generate_env.sh` et ne sont jamais versionnés.

## Analyses produites

| Fiche | Sujet |
|---|---|
| [Amadey](reports/fiche_amadey.md) | Fiche capacité, chargeur observé dans le lab RedLine, mode opératoire ATT&CK et détections |

Les fiches sont dans `reports/` et suivent le modèle `reports/MODELE_fiche_acteur.md`.

## Journal

Le fichier `docs/journal.md` retrace la construction du labo, les problèmes rencontrés et leur résolution.
