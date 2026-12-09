# RAPPORT DevSecOps · NexaNotes

Nom(s) : redhachenouf  
Dépôt GitHub : https://github.com/redhachenouf/nexanotes

## Jour 1 · Pipeline CI, SAST et secrets

### TP 1 · Pipeline CI

- Première exécution verte : [CI sur la PR #1](https://github.com/redhachenouf/nexanotes/actions/runs/47822289750). Le job `build-test` a réussi en **37 secondes**.
- Échec volontaire : [exécution rouge sur la PR #1](https://github.com/redhachenouf/nexanotes/actions/runs/47824467904). Le job a échoué en **16 secondes**, avec `1 failed, 5 passed`. Dans `tests/test_notes.py` à la ligne 31, le test attendait `200` alors que l’API renvoyait `201`. Ligne du log : `FAILED tests/test_notes.py::test_import_yaml - assert 201 == 200`.
- Retour au vert : [exécution après correction du test](https://github.com/redhachenouf/nexanotes/actions/runs/47827258129). Le workflow a réussi en **34 secondes**.
- Protection de branche : la règle **Protection de main** est active. Une pull request et le check `build-test` sont obligatoires pour mettre à jour `main`.

  ![Protection de main active](protection-main.png)

- Refus du push direct sur `main` : GitHub a rejeté le commit vide `24642ee` avec l’erreur `GH013`. Le log indique `Changes must be made through a pull request` et `Required status check "build-test" is expected`.

### TP 2 · Semgrep et Gitleaks

Lors de la [première exécution du TP 2 sur la PR #3](https://github.com/redhachenouf/nexanotes/actions/runs/47834796860), `build-test` a réussi en **28 secondes**, `sast` a échoué en **32 secondes** et `secrets` a échoué en **6 secondes**.

#### Résultats Semgrep

Semgrep a exécuté **57 règles sur 5 fichiers Python**. Les **4 alertes bloquantes** correspondent à deux problèmes dans `app/routes.py`.

| Règle | Fichier et ligne | Gravité | Décision et justification |
|---|---|---|---|
| `rules.sqli-string-concat` | `app/routes.py:52` | ERROR | Corriger. La recherche assemble la requête SQL avec la saisie de l’utilisateur. Utiliser une requête paramétrée. |
| `python.flask.security.injection.tainted-sql-string.tainted-sql-string` | `app/routes.py:53` | ERROR | Corriger. La requête construite à partir de la saisie est exécutée ici. La requête paramétrée corrige les deux alertes SQL. |
| `rules.unsafe-yaml-load` | `app/routes.py:61` | ERROR | Corriger. L’import utilise un chargeur YAML non sécurisé. Utiliser `yaml.safe_load`. |
| `python.lang.security.deserialization.avoid-pyyaml-load.avoid-pyyaml-load` | `app/routes.py:61` | ERROR | Corriger. Cette règle signale le même appel YAML. Utiliser `yaml.safe_load` et renvoyer une erreur HTTP `400` si le YAML est invalide. |

#### Résultat Gitleaks

- **1 résultat** : règle `generic-api-key` dans `app/config.py`, ligne 8, au commit `bd334d4`. Le scan a détecté `PAPERVAULT_API_KEY` dans l’historique Git. La valeur de la clé est masquée dans le log.
- Décision : simuler la révocation de la clé, puis lire sa valeur depuis une variable d’environnement.
- `fetch-depth: 0` récupère tout l’historique Git pour que Gitleaks puisse analyser les anciens commits. `--redact` masque les valeurs détectées dans le log.

#### Preuves après correction

- Révocation simulée : la clé factice PaperVault est considérée comme révoquée pour le TP. Le code lit `PAPERVAULT_API_KEY` depuis une variable d’environnement. L’exception `.gitleaksignore` vise uniquement l’alerte du commit `bd334d4`.
- Pipeline vert après correction : [CI #10 sur la PR #3](https://github.com/redhachenouf/nexanotes/actions/runs/47842627291). Les trois jobs ont réussi : `build-test` en 33 s, `sast` en 31 s et `secrets` en 8 s.
- Contrôles obligatoires sur `main` : `build-test`, `sast` et `secrets`.

  ![Les trois checks obligatoires sur main](checks-obligatoires.png)

## Jour 2 · Dépendances, image et IaC

### TP 3 · Scans Trivy

- Première exécution : `build-test`, `sast` et `secrets` ont réussi. `sca` et `image-scan` ont échoué après avoir détecté des vulnérabilités HIGH ou CRITICAL avec un correctif disponible. [CI sur la PR #4](https://github.com/redhachenouf/nexanotes/actions/runs/48024818934)
- Action Trivy épinglée à un SHA : ce réglage fixe le commit exact de l’action utilisé par le pipeline. Un tag peut être déplacé vers un autre commit.

#### Nombre d’occurrences HIGH et CRITICAL avant et après correction

| Scan | HIGH avant | CRITICAL avant | Total avant | HIGH bloquantes après | CRITICAL bloquantes après |
|---|---:|---:|---:|---:|---:|
| Dépendances du dépôt (`sca`) | 5 | 1 | 6 | 0 | 0 |
| Image Docker — paquets Debian | 126 | 2 | 128 | 0 | 0 |
| Image Docker — paquets Python | 11 | 1 | 12 | 0 | 0 |
| **Image Docker — total (`image-scan`)** | **137** | **3** | **140** | **0** | **0** |

Les chiffres après correction correspondent aux alertes bloquantes dans le périmètre des scans configurés. Trivy filtre les gravités HIGH et CRITICAL et ignore les vulnérabilités sans correctif disponible. Une même CVE peut être comptée plusieurs fois si elle touche plusieurs paquets.

#### Alertes sur les dépendances du dépôt

| Bibliothèque | CVE | Gravité | Version installée | Correctif indiqué par Trivy |
|---|---|---|---|---|
| Flask | `CVE-2023-30861` | HIGH | `2.2.2` | `2.2.5` ou `2.3.2` selon la branche |
| Gunicorn | `CVE-2024-1135` | HIGH | `20.0.4` | `22.0.0` |
| Gunicorn | `CVE-2024-6827` | HIGH | `20.0.4` | `22.0.0` |
| PyYAML | `CVE-2020-14343` | CRITICAL | `5.3.1` | `5.4` |
| Werkzeug | `CVE-2023-25577` | HIGH | `2.2.2` | `2.2.3` |
| Werkzeug | `CVE-2024-34069` | HIGH | `2.2.2` | `3.0.3` |

#### Alertes supplémentaires dans l’image Docker

- Debian : **128 alertes** au premier passage, dont **126 HIGH** et **2 CRITICAL**. [Journal du scan initial de l’image](https://github.com/redhachenouf/nexanotes/actions/runs/48024818934/job/147335048308?pr=4)
- Python : les six alertes relevées par `sca` apparaissent aussi dans l’image. Trivy trouve en plus six alertes HIGH sur `urllib3` 1.26.20, une dépendance indirecte installée dans l’image.

| Bibliothèque | CVE | Gravité | Version installée | Correctif indiqué par Trivy |
|---|---|---|---|---|
| urllib3 | `CVE-2025-66418` | HIGH | `1.26.20` | `2.6.0` |
| urllib3 | `CVE-2025-66471` | HIGH | `1.26.20` | `2.6.0` |
| urllib3 | `CVE-2026-21441` | HIGH | `1.26.20` | `2.6.3` |
| urllib3 | `CVE-2026-44431` | HIGH | `1.26.20` | `2.7.0` |
| urllib3 | `CVE-2026-97687` | HIGH | `1.26.20` | `2.8.0` |
| urllib3 | `CVE-2026-97689` | HIGH | `1.26.20` | `2.8.0` |

#### Corrections et preuves

- Politique de sécurité : `SECURITY-POLICY.md` décrit les contrôles bloquants, les délais de correction et les conditions de validation des exceptions.
- Dépendances Python : passage à Flask `3.1.3`, Werkzeug `3.1.6`, PyYAML `6.0.4`, requests `2.34.2`, Gunicorn `27.0.1` et urllib3 `2.8.0`. Le job `build-test`, qui lance `pytest`, a réussi après les changements.
- Dockerfile : passage à `python:3.12-slim`, installation des dépendances dans une étape de build séparée et exécution avec l’UID `10001`. SQLite écrit dans `/data`, accessible à cet utilisateur.
- `.dockerignore` : exclusion de `.git`, `.venv`, `tests/`, des bases locales `*.db`, des fichiers `.env` et des caches Python.
- Résultat intermédiaire : après le passage à l’image `slim`, Trivy signalait encore **7 HIGH et 0 CRITICAL** côté Debian. Les dernières alertes portaient sur OpenSSL et `libzstd1`. La mise à jour des paquets concernés a permis au scan de passer.
- Exception Trivy : `.trivyignore` contient un exemple commenté pour `CVE-2024-34069`, avec le motif, le responsable, le ticket d’exemple `NEXA-TP3-01` et la date d’expiration `2026-12-15`. L’exception est inactive.
- Pipeline vert après correction : la CI #16 a réussi en **56 s**. `build-test` a réussi en **23 s**, `sca` en **10 s** et `image-scan` en **28 s**. [Voir la CI #16](https://github.com/redhachenouf/nexanotes/actions/runs/47842627291)
- Avertissement de la CI : `actions/cache`, utilisé pendant les scans, cible Node.js 20. GitHub l’a exécuté sous Node.js 24. Les deux jobs Trivy ont réussi.
- Contrôles obligatoires à la fin du TP 3 : `build-test`, `sast`, `secrets`, `sca` et `image-scan`.

  ![Les cinq checks du TP 3 dans la protection de main](checks-obligatoires-tp3.png)

### TP 4 · Checkov et durcissement de l’IaC

Le job `iac` utilise Checkov `3.4.14` avec Python 3.12 sur GitHub Actions. Il analyse `infra/` et `k8s/` séparément, publie les résultats dans le résumé du workflow et échoue si l’un des scans échoue. [Voir la PR #5](https://github.com/redhachenouf/nexanotes/pull/5)

#### Résultats avant et après correction

| Scan | Avant correction | Après un premier durcissement | Dernier passage — CI #26 |
|---|---|---|---|
| Terraform (`infra/`) | 9 réussis, 12 échecs, 0 ignoré | 36 réussis, 9 échecs, 0 ignoré | **40 réussis, 0 échec, 1 ignoré** |
| Kubernetes (`k8s/`) | Au moins 9 échecs visibles dans l’extrait initial | 88 réussis, 2 échecs, 0 ignoré | **88 réussis, 0 échec, 0 ignoré affiché** |

Le total initial Kubernetes reste à relever dans le log complet de la CI #19. Le nombre de contrôles Terraform a évolué avec l’ajout de ressources, dont la clé KMS et le bucket de logs. Les règles exclues par `.checkov.yaml` sont filtrées avant le scan. L’exception Terraform déclarée sur une ressource apparaît dans le compteur `Skipped checks`.

#### Corrections Terraform et Kubernetes

- Terraform, groupe de sécurité : le SSH est limité à la plage fournie par la variable `admin_cidr`. Les règles sont décrites et le trafic sortant est limité au port TCP 443.
- Terraform, bucket d’exports : suppression de l’ACL publique, blocage de l’accès public, chiffrement par une clé KMS avec rotation et politique explicite, versioning et cycle de vie.
- Terraform, journalisation : les accès au bucket d’exports sont enregistrés dans un bucket privé séparé. Ce bucket a le versioning et une durée de rétention de 90 jours, avec expiration des anciennes versions après 30 jours. Les envois multiparties incomplets sont annulés après 7 jours pour les deux buckets. Cette dernière correction a traité `CKV_AWS_300`.
- Kubernetes : exécution avec l’UID `10001`, interdiction du mode privilégié et de l’élévation de privilèges, suppression des capacités Linux, profil `RuntimeDefault` et système de fichiers racine en lecture seule. Des limites et demandes CPU et mémoire ainsi que des sondes sur `/health` ont été ajoutées.
- Kubernetes, réseau et stockage : la `NetworkPolicy` autorise l’accès au port 5000 depuis le même namespace et bloque le trafic sortant. Le lab utilise une seule réplique, avec un volume `emptyDir` temporaire pour SQLite, et une image locale versionnée par le tag `nexanotes:jour2`.

#### Exceptions Checkov

| Contrôle | Référence | Justification |
|---|---|---|
| `CKV2_AWS_5` | `NEXA-TP4-01` | Le groupe de sécurité est un exemple. Le TP ne crée aucune instance à laquelle le rattacher. |
| `CKV_AWS_144` | `NEXA-TP4-02` | Le lab est mono-région et ne prévoit pas de reprise interrégionale. |
| `CKV2_AWS_62` | `NEXA-TP4-03` | Aucun service du lab ne consomme les notifications d’événements S3. Les accès au bucket d’exports sont journalisés. |
| `CKV_AWS_145` | `NEXA-TP4-04` | Exception limitée au bucket de destination des journaux, chiffré avec SSE-S3. Le bucket des exports utilise KMS. |
| `CKV_K8S_15` | `NEXA-TP4-05` | L’image du lab est chargée localement. Un téléchargement systématique nécessiterait un registre. |
| `CKV_K8S_43` | `NEXA-TP4-06` | Le lab utilise un tag local. Le contrôle devra être réactivé lorsque l’image sera publiée et référencée par digest. |

#### Preuve finale

- La **CI #26** a réussi en **1 min 9 s**, avec **0 échec bloquant** dans les deux scans Checkov. [Voir les exécutions de la PR #5](https://github.com/redhachenouf/nexanotes/pull/5/checks)
- Checks obligatoires configurés pour `main` : `build-test`, `sast`, `secrets`, `sca`, `image-scan` et `iac`.

  ![Les six checks du TP 4 dans la protection de main](checks-obligatoires-tp4.png)

## Jour 3 · DAST, SBOM et pipeline complet

- Alertes ZAP avant / après : à compléter.
- SBOM : nombre de composants, dont transitifs, et composant le plus surprenant : à compléter.
- Branche piège : quel job a arrêté chaque faille ?
- Mini-audit : non-conformités trouvées et corrections proposées : à compléter.
### TP 5 - Observation ZAP (CI #30)

Sur la PR #6, ZAP 2.17.1 a relevé 3 types d’alertes et 8 occurrences avant correction. Aucune alerte de gravité élevée. Le rapport HTML ne donne pas la confiance de ces alertes.

| Règle | Alerte | Risque | Occurrences | Correction envisagée |
|---|---|---|---:|---|
| 10038 | Content-Security-Policy absent | Moyen | 2 | Définir une CSP restrictive sur toutes les réponses. |
| 10063 | Permissions-Policy absent | Faible | 3 | Désactiver la caméra, le micro et la géolocalisation, inutiles pour NexaNotes. |
| 10049 | Réponse pouvant être mise en cache | Informatif | 3 | Vérifier les données renvoyées et utiliser Cache-Control: no-store pour les notes privées. |

Les URL citées sont /, /robots.txt et /sitemap.xml. ZAP indique 100 % de réponses HTTP 4xx. Les routes /health et /notes ne figurent pas dans les alertes. Les règles 10020 et 10021 seront bloquantes au prochain passage. Aucune alerte de ces deux types ne figure dans ce premier rapport.

### TP 5 - Blocage ZAP (CI #31)

Sur la PR #6, le premier scan en mode observation a réussi lors de
l’exécution #30. Après le passage en mode bloquant, le job `dast`
de l’exécution #31 a échoué avec le code de sortie `1`. Le rapport
`zap-bloquant` recense trois types d’alertes avant correction.

| Règle ZAP | Constat | Risque | Confiance | Occurrences | Correction |
|---|---|---|---|---:|---|
| 10038 | En-tête Content-Security-Policy absent | Moyen | Élevée | 2 | Définir une politique CSP adaptée à l’API. |
| 10063 | En-tête Permissions-Policy absent | Faible | Moyenne | 3 | Désactiver la caméra, le microphone et la géolocalisation, inutiles pour NexaNotes. |
| 10049 | Réponses pouvant être mises en cache | Informatif | Moyenne | 3 | Envoyer `Cache-Control: no-store` pour éviter la conservation des réponses de l’API. |

La règle bloquante 10038 concernait `/` et `/sitemap.xml`. Ces deux URL
renvoient une erreur 404 dans NexaNotes. Le correctif ajoute donc les
en-têtes au niveau de Flask pour couvrir aussi les réponses d’erreur.
Il ajoute également `X-Frame-Options: DENY` et
`X-Content-Type-Options: nosniff`.

Le test vérifie les en-têtes sur deux réponses HTTP 200 (`/health` et
`/notes`) et deux réponses HTTP 404 (`/` et `/sitemap.xml`).

### TP 5 - Résultat après correction (CI #32)

Après le [correctif Flask `508bfd6`](https://github.com/redhachenouf/nexanotes/commit/508bfd6),
la CI de la [PR #6](https://github.com/redhachenouf/nexanotes/pull/6) a réussi en
**2 min 24 s**. Les règles bloquantes de ZAP sont restées actives.

| Signalement ZAP | Avant · CI #31 | Après · CI #32 |
|---|---:|---:|
| `10038-1` · En-tête Content-Security-Policy absent | 2 occurrences | 0 |
| `10063-1` · En-tête Permissions-Policy absent | 3 occurrences | 0 |
| `10049-3` · Réponse pouvant être mise en cache | 3 occurrences | 0 |
| `10049-1` · Réponse non stockable en cache | 0 | 2 occurrences |

Le rapport final ne contient aucune alerte de risque élevé, moyen ou faible.
Le seul signalement est informatif. Sur `/` et `/robots.txt`, ZAP a relevé
la directive `no-store`, ajoutée pour empêcher la mise en cache des réponses.

Le scan final a observé deux URL, toutes deux en erreur HTTP 4xx.
Sa couverture est donc limitée. Le test pytest complète cette vérification
en contrôlant aussi les en-têtes sur deux routes qui répondent en HTTP 200,
`/health` et `/notes`.

### TP 6 - Inventaire et premier scan Grype (CI #35)

Sur la [PR #7](https://github.com/redhachenouf/nexanotes/pull/7), Syft a produit
une SBOM CycloneDX à partir de la même image Debian 13 que celle analysée par
Trivy. L’artefact `nexanotes-sbom` contient la SBOM, l’inventaire et le rapport Grype.

| Mesure | Résultat |
|---|---:|
| Composants CycloneDX | 2 818 |
| Dont fichiers | 2 701 |
| Paquets Python distincts | 15 |
| Présents dans `requirements.txt` | 6 |
| Absents de `requirements.txt` | 9 |

Les huit dépendances indirectes relevées sont `blinker`, `certifi`,
`charset-normalizer`, `click`, `idna`, `itsdangerous`, `jinja2` et `markupsafe`.
Le neuvième paquet est `pip`, l’outil d’installation. La SBOM le retrouve
dans le Python de l’image et dans l’environnement virtuel de l’application.

Grype a relevé 57 correspondances HIGH et aucune CRITICAL. Ces 57 correspondances
représentent 16 CVE distinctes réparties sur 21 paquets Debian. Par exemple,
`CVE-2026-119373` est associée à `libsqlite3-0` en version `3.46.1-7+deb13u2`.
Pour chacune des 57 correspondances, le rapport indique `wont-fix` et ne fournit
aucune version corrigée. Le seuil `--fail-on high` a donc bloqué le job avec le code 2.

La configuration Trivy exclut les vulnérabilités sans correctif avec
`ignore-unfixed: true`. Grype conserve le seuil HIGH, y compris pour ces
résultats. Les deux contrôles portent sur la même image avec des filtres différents.

Une variante basée sur Python 3.12 Alpine est mise à l’essai sur la PR.
Son résultat sera documenté après la nouvelle exécution.

### TP 6 - Comparaison Debian et Alpine (CI #36)

| Mesure | Debian 13 · CI #35 | Alpine 3.24.4 · CI #36 |
|---|---:|---:|
| Composants CycloneDX | 2 818 | 747 |
| Paquets Python distincts | 15 | 15 |
| Paquets Python absents de requirements.txt | 9 | 9 |
| Correspondances Grype HIGH | 57 | 1 |
| Correspondances Grype CRITICAL | 0 | 0 |

La CI #36 reste bloquée par CVE-2026-119586. Grype associe cette CVE
à sqlite-libs 3.54.1-r0 par correspondance CPE avec la base NVD.
Son rapport ne fournit aucune version corrigée.

L'avis de SQLite (https://sqlite.org/cves.html) concerne la commande
de récupération du programme sqlite3. La SBOM recense la bibliothèque.
La CI vérifie donc séparément si l'exécutable est présent dans l'image.

L'exception proposée porte uniquement sur cette CVE, ce paquet APK et
cette version. Elle est conditionnée à l'absence vérifiée de l'exécutable
et expire le 8 janvier 2027. Le seuil Grype reste fixé à HIGH.

### TP 6 - Validation finale des scans (CI #37)

Sur la [PR #7](https://github.com/redhachenouf/nexanotes/pull/7), la CI du
commit `33404da` a réussi en 3 min 56 s. Les rapports `nexanotes-sbom`
et `zap-bloquant` ont tous les deux été publiés.

La SBOM de l’image Alpine 3.24.4 contient 747 composants, dont 679 fichiers.
Elle recense 15 paquets Python distincts. Parmi les 9 absents de
`requirements.txt`, 8 sont des dépendances indirectes et le dernier est `pip`.

Grype compte 30 correspondances actives : 24 Medium, 4 Low et 2 Negligible.
Aucune n’atteint le seuil HIGH ou CRITICAL. La CI a vérifié l’absence de
l’exécutable `sqlite3` dans l’image. Une seule correspondance HIGH figure
dans `ignoredMatches` : `CVE-2026-119586` sur `sqlite-libs 3.54.1-r0`.
La décision est limitée à cette version et expire le 8 janvier 2027.

Le scan ZAP a également réussi. Il conserve un signalement informatif
`10049-1` sur `/` et `/robots.txt`, où il a observé la directive `no-store`.

### TP 7 - Publication dans GHCR (CI #41)

Sur la [PR #8](https://github.com/redhachenouf/nexanotes/pull/8), 11 contrôles
ont réussi et le job de publication a été ignoré, conformément à la règle
réservant la publication aux push sur `main`.

Après la fusion du commit `53bd95a`, la [CI #41](https://github.com/redhachenouf/nexanotes/actions/runs/48290028730)
a réussi en **4 min 34 s**. L’image a été construite une seule fois.
Les jobs suivants ont vérifié l’empreinte de son archive avant de l’utiliser
pour les analyses, le test dynamique et la publication.

| Contrôle | Résultat sur `main` |
|---|---|
| Trivy sur les dépendances | 1 MEDIUM, aucun résultat bloquant |
| Trivy sur l’image | 11 MEDIUM et 2 LOW, aucun résultat bloquant |
| Checkov | Terraform : 40 réussis, 0 échec, 1 ignoré. Kubernetes : 88 réussis, 0 échec |
| SBOM | 747 composants et 15 paquets Python distincts, dont 9 absents de `requirements.txt` |
| Grype | Absence de l’exécutable `sqlite3` confirmée. Exception ciblée du TP 6 appliquée |
| ZAP | Job réussi et rapport `zap-bloquant` archivé |

Image publiée par le job `publish` :

`ghcr.io/redhachenouf/nexanotes:sha-53bd95a7281f533b51650aa81ae8349c8c10a2a7`

Le SHA-256 de l’archive `image.tar` utilisée par les jobs est
`714045b05679d46b4924193558dabd123f132ea7922ef02c6df5af1dd14f6cd2`.

### TP 7 - Test de blocage (CI #43)

Sur la [PR de test #10](https://github.com/redhachenouf/nexanotes/pull/10),
le commit `6d22698` ajoute une clé fictive et un fichier de dépendances de test.
La [CI #43](https://github.com/redhachenouf/nexanotes/actions/runs/48304412113)
montre les résultats suivants.

| Contrôle | Résultat observé |
|---|---|
| `secrets` | Gitleaks détecte une clé fictive avec la règle `generic-api-key` dans `tp7-fixtures/partner.py`, ligne 1. Le journal masque sa valeur. |
| `sca` | Trivy détecte `CVE-2020-14343` sur `pyyaml==5.3.1`. La sévérité est `CRITICAL` et la version corrigée indiquée est `5.4`. |
| `pipeline-ok` | Le contrôle final échoue. La protection de `main` bloque la fusion. |

Les jobs `build-test`, `sast` et `iac` ont réussi. Les échecs de la première
vague ont empêché la construction de l’image et les étapes `image-scan`,
`sbom` et `dast`. Le job `publish` est réservé aux push sur `main`.

### TP 7 - Semgrep et Checkov sur la branche piege

Sur la [PR #10](https://github.com/redhachenouf/nexanotes/pull/10),
le SAST a repéré la concaténation SQL dans un exemple utilisant un curseur fictif.
La [CI #45](https://github.com/redhachenouf/nexanotes/actions/runs/48305474331)
a signalé une ERROR et une WARNING. La règle bloquante est
`rules.sqli-string-concat`, dans `tp7-fixtures/cas_semgrep.py` à la ligne 11.

| Analyse de la CI #47 | Réussis | Échecs | Ignorés | Preuve |
|---|---:|---:|---:|---|
| Terraform | 45 | 1 | 1 | `CKV_AWS_24` sur `aws_security_group.tp7_ssh`, dans `infra/tp7-fixtures/ssh.tf`, lignes 5 à 22. Le groupe autorise SSH depuis toute adresse IPv4. |
| Kubernetes | 153 | 11 | 0 | Parmi les onze échecs du modèle `PodTemplate.nexanotes.tp7-checkov`, `CKV_K8S_16` détecte le mode privilégié. |

La [CI #46](https://github.com/redhachenouf/nexanotes/actions/runs/48307348762)
avait déjà détecté le cas Kubernetes. Pour le groupe Terraform, le premier essai
avec `count = 0` ne déclenchait pas le contrôle SSH. Une précondition fixée à
`false` a permis l'analyse tout en empêchant la création du groupe.

Sur le commit `7e45b5c`, la [CI #47](https://github.com/redhachenouf/nexanotes/actions/runs/48308299224)
a bloqué la PR en 49 secondes. Le job `build-test` a réussi. Les jobs `sast`,
`secrets`, `sca`, `iac` et `pipeline-ok` ont échoué. Le scan SCA a compté
un résultat MEDIUM et un CRITICAL, dont un seul bloquant. La construction de
l'image, son scan, la SBOM et ZAP ont été ignorés. Aucune image n'a été publiée.

### TP 7 - Blocage de l’image root (CI #49)

Les échecs de la première vague ont empêché le job habituel `image-scan`
de démarrer sur la PR #10. Le job indépendant `tp7-image-temoin` a donc
testé la même matrice Trivy sur deux images contenant uniquement du texte.

Avec le contrôle de configuration activé, Trivy n’a signalé aucune alerte
`DS-0002` pour l’UID `10001`. Pour l’image `root.tar`, il a détecté
`DS-0002` en sévérité `HIGH`. La matrice a bloqué le job avec le code `1`.

[Voir la preuve dans la CI #49](https://github.com/redhachenouf/nexanotes/actions/runs/48314067997/job/148338623588#step:8:55).

La [PR de test #10](https://github.com/redhachenouf/nexanotes/pull/10)
a été fermée sans fusion. La branche distante `piege` a ensuite été supprimée.
