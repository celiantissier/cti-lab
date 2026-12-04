# Journal de construction

## Étape 1, déploiement

* Création du dépôt, scripts d'installation d'OpenCTI.
* Première cible Azure for Students abandonnée. L'offre impose des régions autorisées et des quotas de vCPU par famille de VM qui ne peuvent pas être augmentés, et aucune taille de 16 Go n'était déployable.
* Migration vers Oracle Cloud, instance ARM Ampere A1 (4 OCPU, 24 Go). Vérification préalable que les images Docker d'OpenCTI, d'Elasticsearch et des connecteurs MITRE et AlienVault existent en arm64.
* Erreur « Out of capacity » sur VM.Standard.A1.Flex dans la région de Paris, qui n'a qu'un domaine de disponibilité, en 4 OCPU comme en 2 OCPU. Écriture de `infra/oci_retry_launch.sh`, qui relance la création toutes les minutes depuis Cloud Shell jusqu'à libération de capacité.
* Bascule sur une VM AMD (VM.Standard.E4.Flex, 2 OCPU soit 4 vCPU, 16 Go) financée par les crédits de l'essai gratuit, créée avec `infra/oci_launch_amd.sh`. Le script de relance ARM reste disponible pour revenir à l'offre Always Free à la fin de l'essai.
* XTM One, inclus par défaut dans le docker-compose officiel, n'est pas démarré, il n'est pas utile pour ce labo.

## Étape 2, connecteurs et durcissement

* OpenCTI opérationnel sur la VM AMD. Le connecteur MITRE ATT&CK a importé plus de 2 500 objets, AlienVault OTX récupère ses premiers pulses.
* OpenCTI signale que les connecteurs tournent avec le compte admin. Création d'un compte de service dédié, rattaché au groupe Connectors, et bascule de tous les connecteurs sur son jeton (`infra/set_connectors_token.sh`), pour appliquer le moindre privilège.
* Ajout du flux MISP OSINT du CIRCL (connecteur misp-feed), limité aux événements de la dernière année.
* Le connecteur MISP plantait au démarrage (`Invalid ISO-8601 datetime`). Cause, les dates non entre guillemets dans le fichier YAML étaient interprétées comme des dates par docker compose, puis réécrites au format `AAAA-MM-JJ 00:00:00 +0000 UTC`. Correction, mise entre guillemets des dates du connecteur MISP et du connecteur AlienVault, qui recevait la même valeur déformée.

## Étape 3, première analyse dans la plateforme

* Création du rapport « RedLine, analyse mémoire d'un poste infecté par Amadey » à partir du write-up de dfir-notes.
* Ajout du malware Amadey (importé par MITRE, S1025) et de quatre techniques ATT&CK, puis création de trois observables, l'IP de commande, l'URL de la passerelle et le fichier oneetx.exe. Indicateurs générés pour l'IP et l'URL seulement.
* Recherche préalable de chaque observable dans la base. Aucun n'était connu des flux AlienVault et MISP.
* Sept relations tracées dans le graphe du rapport. Pour T1071.001, OpenCTI a signalé une relation MITRE existante. Les trois autres techniques n'étaient pas reliées à Amadey dans la base et ont été ajoutées à partir des preuves.
* Erreur corrigée en cours de route, les dates d'observation proposées par défaut étaient celles de la saisie. Remplacées par celles de la capture mémoire.
* La vue matrice a révélé la nouvelle organisation d'ATT&CK, avec Stealth et Defense Impairment à la place de Defense Evasion. Le write-up a été mis à jour en conséquence.

<!-- Ajouter ici chaque étape, chaque erreur rencontrée et sa solution. C'est la partie la plus utile en entretien. -->
