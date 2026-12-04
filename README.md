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

| Analyse | Où | Sujet |
|---|---|---|
| RedLine | Rapport dans OpenCTI, captures ci-dessous | Analyse mémoire d'un poste infecté par Amadey, modélisée en STIX |
| [Amadey](reports/fiche_amadey.md) | Fiche dans le dépôt | Fiche capacité, mode opératoire ATT&CK et détections |

### RedLine, modélisé dans OpenCTI

L'enquête mémoire [RedLine](https://github.com/celiantissier/dfir-notes/blob/main/writeups/cyberdefenders_redline.md) a été traduite en un rapport OpenCTI de type internal-report, marqué TLP:CLEAR et noté B1 selon le code de l'Amirauté (source plutôt fiable, information recoupée par VirusTotal et les réponses du lab).

![Graphe du rapport RedLine](docs/img/graphe_redline.png)

| Source | Relation | Cible | Confiance | Preuve |
|---|---|---|---|---|
| Amadey | uses | T1071.001, Web Protocols | 100 | netscan, HTTP vers 77.91.124.20:80 |
| Amadey | uses | T1053.005, Scheduled Task | 75 | pstree, relance par le svchost du Planificateur de tâches |
| Amadey | uses | T1218.011, Rundll32 | 75 | pstree, oneetx.exe lance rundll32.exe |
| Amadey | uses | T1055, Process Injection | 50 | malfind, zone RWX avec en-tête MZ, hypothèse alternative au dépaquetage |
| Amadey | communicates-with | 77.91.124.20 | 100 | netscan, VirusTotal |
| Amadey | communicates-with | http://77.91.124.20/store/games/index.php | 100 | strings sur la mémoire |
| oneetx.exe | related-to | Amadey | 100 | filescan, échantillon lancé depuis le dossier Temp |

Choix de modélisation

* Les dates d'observation de chaque relation sont celles de la capture mémoire, pas celles de la saisie.
* Un indicateur a été créé à partir de l'IP et de l'URL, pas à partir du nom de fichier, trop facile à changer pour l'attaquant.
* Les niveaux de confiance séparent les faits observés (100) de leur interprétation (75) et des hypothèses (50). T1055 reste une hypothèse, car malfind montre du code exécutable dans le processus oneetx.exe lui même, ce qui correspond aussi bien à un dépaquetage (T1027.002).
* Parmi les quatre techniques, seule T1071.001 était déjà reliée à Amadey par MITRE. Les trois autres viennent de l'analyse.

![Matrice ATT&CK du rapport](docs/img/matrice_redline.png)

La matrice suit la version actuelle d'ATT&CK, où Defense Evasion a été scindée en Stealth (TA0005) et Defense Impairment (TA0112). T1055 et T1218 apparaissent dans Stealth.

Les fiches sont dans `reports/` et suivent le modèle `reports/MODELE_fiche_acteur.md`.

## Journal

Le fichier `docs/journal.md` retrace la construction du labo, les problèmes rencontrés et leur résolution.
