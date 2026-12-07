# RAPPORT DevSecOps · NexaNotes

Nom(s) : redhachenouf  
Dépôt GitHub : https://github.com/redhachenouf/nexanotes

## Jour 1 · Pipeline CI, SAST et secrets

- Première exécution verte : [CI sur la PR #1](https://github.com/redhachenouf/nexanotes/actions/runs/47822289750). Le job `build-test` a réussi en **37 secondes**.
- Échec volontaire d’un test : [exécution rouge sur la PR #1](https://github.com/redhachenouf/nexanotes/actions/runs/47824467904). Le job `build-test` a échoué en **16 secondes**, avec `1 failed, 5 passed`. Dans `tests/test_notes.py` à la ligne 31, le test attendait `200` alors que l’API renvoyait `201`. Ligne du log : `FAILED tests/test_notes.py::test_import_yaml - assert 201 == 200`.
- Retour au vert : [exécution après correction du test](https://github.com/redhachenouf/nexanotes/actions/runs/47827258129). Le workflow a réussi en **34 secondes**.
- Protection de branche : la règle **Protection de main** est active. Une pull request et le check `build-test` sont obligatoires pour mettre à jour `main`.

  ![Protection de main active](protection-main.png)

- Preuve du refus d’un push direct sur `main` : GitHub a rejeté le commit vide `24642ee` avec l’erreur `GH013`. Le log indique `Changes must be made through a pull request` et `Required status check "build-test" is expected`.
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