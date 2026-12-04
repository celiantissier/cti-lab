# Fiche capacité, Amadey

**Type** Malware, chargeur (loader) et botnet
**Niveau de confiance global** Élevé sur le fonctionnement, qui est documenté par plusieurs sources indépendantes et observé dans ma propre analyse mémoire. Faible sur les opérateurs, puisque l'outil est vendu à de nombreux clients.
**Sources principales** [MITRE ATT&CK S1025](https://attack.mitre.org/software/S1025/), [Splunk Threat Research](https://www.splunk.com/en_us/blog/security/amadey-threat-analysis-and-detections.html), mon analyse du lab CyberDefenders RedLine ([write-up](https://github.com/celiantissier/dfir-notes/blob/main/writeups/cyberdefenders_redline.md))

## En bref

Amadey est un cheval de Troie actif depuis au moins octobre 2018, utilisé pour prendre pied sur un poste Windows puis y déposer d'autres malwares, souvent des voleurs d'informations comme RedLine Stealer. Il est proposé comme service à des clients cybercriminels, ce qui en fait une capacité partagée par plusieurs opérateurs plutôt que la signature d'un groupe unique. Pour une organisation, une infection Amadey est le signe avant-coureur d'un vol d'identifiants, voire d'une intrusion plus grave.

## Pourquoi cette fiche

Je l'ai rédigée après avoir identifié Amadey dans l'image mémoire du lab RedLine. Elle relie ce que j'ai observé à ce qu'en disent les sources publiques, et sert de base aux règles de détection du dépôt detection-engineering.

## Mode opératoire

| Phase | Technique ATT&CK | Comportement documenté | Observé dans RedLine |
|---|---|---|---|
| Exécution | T1204.002 | Exécution d'un binaire qui se copie dans `%TEMP%\<dossier aléatoire>\` | Oui, `Temp\c3912af058\oneetx.exe` |
| Évasion | T1027.002 | Binaire empaqueté, décompressé en mémoire | Oui, zone RWX avec en-tête MZ |
| Persistance | T1053.005 | Création d'une tâche planifiée | Oui, relance par le Planificateur de tâches |
| Persistance | T1547.001 | Modification des clés de registre du dossier de démarrage | Non vérifié |
| Évasion | T1218.011 | Modules `cred64.dll` et `clip64.dll` exécutés par `rundll32.exe` | Oui pour rundll32, DLL non vérifiée |
| Commande et contrôle | T1071.001 | Communication HTTP avec un panneau de contrôle en PHP | Oui, `77.91.124.20:80` |
| Transfert d'outils | T1105 | Téléchargement et exécution d'autres malwares | Non vérifié |
| Collecte | T1005 | Collecte d'informations sur le poste | Non vérifié |

## Lecture selon le Diamond Model

| Sommet | Ce qu'on sait |
|---|---|
| Adversaire | Inconnu. Amadey est vendu à plusieurs clients, l'outil seul ne permet pas d'attribuer |
| Capacité | Amadey, puis les malwares qu'il télécharge |
| Infrastructure | Serveur de commande HTTP avec panneau PHP, ici `77.91.124.20` |
| Victime | Postes Windows d'utilisateurs, sans ciblage sectoriel particulier |

## Détection

* Règles Sigma tirées de cette fiche, dans [detection-engineering](https://github.com/celiantissier/detection-engineering), sur l'exécution depuis un sous-dossier hexadécimal de Temp, rundll32 lancé depuis Temp et la création de tâche planifiée vers Temp.
* Indicateurs utiles à court terme, l'adresse `77.91.124.20` et le chemin observé. Ils sont fragiles (bas de la pyramide de la douleur), les règles comportementales durent plus longtemps.

## Ce que je ne sais pas

* Qui opérait cette campagne précise et quel était le vecteur initial. La mémoire ne montre pas le processus qui a lancé Amadey.
* Quels malwares ont été téléchargés ensuite. Il faudrait le disque du poste et les journaux du proxy.
