# RAPPORT DevSecOps · NexaNotes

Nom(s) : redhachenouf  
Dépôt GitHub : https://github.com/redhachenouf/nexanotes

## Jour 1 · Pipeline CI, SAST et secrets

- Lien de la première exécution verte : [CI sur la PR #1](https://github.com/redhachenouf/nexanotes/actions/runs/47822289750). Le job `build-test` a réussi en **37 secondes**.
- Échec volontaire d’un test : [exécution rouge sur la PR #1](https://github.com/redhachenouf/nexanotes/actions/runs/47824467904). Le job `build-test` a échoué en **16 secondes**, avec `1 failed, 5 passed`. Dans `tests/test_notes.py` à la ligne 31, le test attendait le code HTTP `200` alors que l’API renvoyait `201`. Ligne du log : `FAILED tests/test_notes.py::test_import_yaml - assert 201 == 200`.
- Capture de la protection de branche : à ajouter.
- Preuve du refus d’un push direct sur `main` : à ajouter.
- Findings Semgrep (règle, fichier et ligne, gravité, décision, justification) : à compléter.
- Findings Gitleaks (règle, fichier et ligne, gravité, décision, justification) : à compléter.
- Révocation simulée de la clé : à documenter.
- Preuve des échecs SAST et secrets, puis du pipeline vert après correction : à ajouter.
- Capture des contrôles obligatoires `build-test`, `sast` et `secrets` : à ajouter.

## Jour 2 · Dépendances, image et IaC

- Nombre de CVE HIGH/CRITICAL avant / après (`trivy fs`, `trivy image`) : à compléter.
- Exceptions déclarées (`.trivyignore`) et justification : à compléter.
- Contrôles Checkov en échec avant / après, suppressions justifiées : à compléter.

## Jour 3 · DAST, SBOM et pipeline complet

- Alertes ZAP avant / après : à compléter.
- SBOM : nombre de composants, dont transitifs, et composant le plus surprenant : à compléter.
- Branche piège : quel job a arrêté chaque faille ?
- Mini-audit : non-conformités trouvées et corrections proposées : à compléter.