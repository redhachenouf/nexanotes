\# Politique de sécurité — NexaNotes



\## Contrôles avant fusion



\- `build-test` doit réussir. Il lance les tests Python et construit l’image Docker.

\- `sast` bloque sur les alertes Semgrep de niveau `ERROR`.

\- `secrets` bloque si Gitleaks détecte un secret dans l’historique Git, sauf exception approuvée et documentée.

\- `sca` et `image-scan` bloquent sur les vulnérabilités `HIGH` et `CRITICAL` pour lesquelles un correctif est disponible. L’analyse d’image recherche aussi les mauvaises configurations et les secrets.

\- Les modifications de `main` passent par une pull request. Les jobs `sca` et `image-scan` seront ajoutés aux contrôles obligatoires une fois les corrections validées.



\## Délais de correction



| Gravité | Délai à compter de la détection |

|---|---|

| CRITICAL | 48 heures si un correctif est disponible |

| HIGH | 7 jours si un correctif est disponible |

| MEDIUM | 30 jours |

| LOW | 90 jours |



Quand aucun correctif n’est disponible pour une alerte HIGH ou CRITICAL, ouvrir un ticket, désigner un responsable et réévaluer le risque chaque semaine. Le filtre `ignore-unfixed` écarte ces alertes du contrôle bloquant Trivy.



\## Exceptions



Toute exception doit indiquer l’identifiant de l’alerte, le composant touché, le motif, le responsable, le ticket de suivi et la date d’expiration.



Les exceptions Trivy sont déclarées dans `.trivyignore`, avec `exp:AAAA-MM-JJ`. Elles doivent être justifiées dans la pull request et validées par le référent du projet avant fusion. À l’échéance, le responsable retire l’exception ou soumet une nouvelle justification.



\## Règles à respecter



\- Aucun vrai mot de passe, jeton ou secret dans le code, l’historique Git ou l’image Docker.

\- Aucun push direct sur `main` ni désactivation d’un contrôle pour faire passer une pull request.

\- Aucune exception générale qui masque une famille entière d’alertes.

\- L’image d’exécution doit utiliser un compte non root.

