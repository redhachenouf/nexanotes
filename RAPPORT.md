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

- Nombre de CVE HIGH/CRITICAL avant / après (`trivy fs`, `trivy image`) : à compléter.
- Exceptions déclarées (`.trivyignore`) et justification : à compléter.
- Contrôles Checkov en échec avant / après, suppressions justifiées : à compléter.

## Jour 3 · DAST, SBOM et pipeline complet

- Alertes ZAP avant / après : à compléter.
- SBOM : nombre de composants, dont transitifs, et composant le plus surprenant : à compléter.
- Branche piège : quel job a arrêté chaque faille ?
- Mini-audit : non-conformités trouvées et corrections proposées : à compléter.