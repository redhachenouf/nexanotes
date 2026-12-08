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
- Pipeline vert après correction : la CI #16 a réussi en **56 s**. `build-test` a réussi en **23 s**, `sca` en **10 s** et `image-scan` en **28 s**. [Voir la CI #16](https://github.com/redhachenouf/nexanotes/actions/runs/48028222168)
- Avertissement de la CI : `actions/cache`, utilisé pendant les scans, cible Node.js 20. GitHub l’a exécuté sous Node.js 24. Les deux jobs Trivy ont réussi.
- Contrôles sélectionnés dans la protection de `main` : `build-test`, `sast`, `secrets`, `sca` et `image-scan`.

  ![Les cinq checks du TP 3 dans la protection de main](checks-obligatoires-tp3.png)

### TP 4 · Checkov et durcissement de l’IaC

| Dossier analysé | Contrôles en échec avant | Contrôles en échec après |
|---|---|---|
| `infra/` — Terraform | À relever | À relever |
| `k8s/` — Kubernetes | À relever | À relever |

- Corrections Terraform et Kubernetes : à compléter.
- Contrôles écartés dans `.checkov.yaml`, justification et ticket : à compléter.
- Résultat du job `iac` et ajout aux contrôles obligatoires de `main` : à vérifier.

## Jour 3 · DAST, SBOM et pipeline complet

- Alertes ZAP avant / après : à compléter.
- SBOM : nombre de composants, dont transitifs, et composant le plus surprenant : à compléter.
- Branche piège : quel job a arrêté chaque faille ?
- Mini-audit : non-conformités trouvées et corrections proposées : à compléter.