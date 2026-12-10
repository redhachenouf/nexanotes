# Mini-audit du workflow de release de Corp Apps

**Redha Chenouf · Mastère Cybersécurité A2 · DevSecOps · Jour 3**

**Décision proposée — suspendre la publication depuis les pull requests.** Le workflow peut construire le code proposé par un contributeur puis remplacer `corp/app:latest` avant revue et fusion. Le fichier demande aussi d’afficher le jeton du registre. Ces deux opérations sont prioritaires.

**Périmètre.** Analyse statique des 18 lignes de [legacy.yml](legacy.yml), selon les dix contrôles de la page 5 du sujet. Aucun dépôt Corp Apps, réglage GitHub, journal ni registre n’a été inspecté. Les constats portent sur ce que ce fichier garantit. Ils ne prouvent ni fuite de jeton ni publication malveillante. Les résultats des CI NexaNotes ne sont pas des preuves d’exécution pour Corp Apps.

## Grille des dix contrôles

| N° | Contrôle | Verdict | Preuve et risque | Correction proposée |
|---:|---|---|---|---|
| 1 | Permissions minimales | Non conforme | L. 5, `permissions: write-all` accorde des droits d’écriture bien au-delà des besoins des scans. L. 7, un seul job en bénéficie. | Donner `contents: read` aux contrôles. Isoler la publication Docker Hub dans un job sans permission d’écriture GitHub. |
| 2 | Actions tierces épinglées par SHA | Non conforme | L. 10 et 15, Checkout et Gitleaks suivent `@master`. Le code téléchargé peut changer sans modification du workflow. | Épingler chaque action à un SHA complet vérifié. Épingler aussi les images des outils à leur digest et revoir les mises à jour. |
| 3 | Aucun secret affiché ou en clair | Non conforme | L. 12, `echo` demande d’écrire le jeton dans le journal. Le fichier contient une référence au secret. Sa valeur réelle et son éventuelle exposition sont inconnues. | Supprimer cette ligne. Injecter le jeton dans la seule étape de connexion et le transmettre sur l’entrée standard. Si le workflow a tourné avec un vrai jeton, examiner les accès et le révoquer en cas d’exposition possible. |
| 4 | Déclencheur sûr | Non conforme | L. 4 et 10–11, `pull_request_target` est combiné au checkout du commit proposé. L. 16–18, le même job construit puis publie ce contenu. | Tester sur `pull_request`, sans secret de publication. Autoriser la publication uniquement après un `push` sur la branche `main` protégée. |
| 5 | Recherche de secrets dans l’historique | Non conforme | L. 10–11 et 15, Gitleaks est présent, mais le checkout ne demande pas l’historique complet. Le workflow ne garantit donc pas la détection d’un secret supprimé dans un ancien commit. | Récupérer toutes les références avec `fetch-depth: 0`, puis lancer Gitleaks sur les commits accessibles avec `--all` et masquer les valeurs détectées. |
| 6 | SAST avec seuil bloquant | Non conforme | L. 13, `semgrep scan --config auto` ne définit aucun seuil et ne demande pas un échec en cas de détection. Une alerte grave peut laisser le contrôle vert. | Utiliser un jeu de règles adapté au code. Pour l’exemple Python, bloquer les alertes `ERROR` avec `--severity ERROR --error`. |
| 7 | SCA et scan d’image | Non conforme | L. 13–18, aucune analyse des dépendances ni de l’image construite avant le push. Une dépendance bloquante ou une image mal configurée peut être distribuée. | Analyser le dépôt avec Trivy, puis l’image exacte destinée au registre. Bloquer les CVE du KEV, les CRITICAL et les HIGH corrigibles, ainsi que les secrets et les erreurs de configuration d’image prévues par la règle. |
| 8 | Scan de l’infrastructure déclarative | Non conforme | L. 16, une définition de build est utilisée. Aucun contrôle du Dockerfile n’apparaît. Le fichier ne permet pas de savoir si Corp Apps possède aussi du Terraform ou des manifestes Kubernetes. | Contrôler le Dockerfile avec Checkov, puis le Terraform et Kubernetes présents. Consigner séparément les technologies absentes après inventaire du dépôt. |
| 9 | DAST sur une recette | Non conforme | L. 16–18, l’image passe directement de la construction à la publication. Aucune application de recette n’est démarrée ni testée en HTTP. | Démarrer l’image sur le runner, vérifier une réponse HTTP 200 et lancer ZAP Baseline. Bloquer l’absence de CSP ou de protection contre le clickjacking sur les routes couvertes. |
| 10 | Contrôles bloquants sans tolérance d’échec | Non conforme | L. 14, `continue-on-error: true` neutralise un échec de l’étape Semgrep. La ligne 18 ne dépend d’aucune validation générale. | Enlever la tolérance. Exiger que chaque contrôle ait réussi, y compris si un job a été ignoré. Rendre `release-ok` obligatoire sur `main` et conditionner la publication à sa réussite. |

**Lecture du résultat.** Les dix points de la grille sont non conformes dans le périmètre observé. Les points 6 et 10 décrivent deux décisions différentes. La première détermine si l’outil signale un échec. La seconde détermine si le pipeline s’arrête quand l’outil échoue. À la ligne 17, `--password-stdin` est une bonne pratique. L’affichage explicite du secret se trouve à la ligne 12.

## Restitution orale · environ trois minutes en binôme

**Intervenant 1 · 0:00–1:25**

Nous avons audité le fichier qui publie l’image Docker de Corp Apps. Il fait dix-huit lignes. Pour comprendre le risque, nous avons suivi le trajet d’une modification, depuis l’ouverture d’une pull request jusqu’au registre où les utilisateurs récupèrent l’image.

Le premier problème apparaît dès le déclenchement. Quand une personne propose une modification, le workflow récupère son commit, construit l’image et peut la publier sous le tag « latest ». Une équipe qui télécharge ce tag pourrait donc recevoir une version avant même que la modification ait été approuvée. Notre première correction est de séparer les deux moments. Sur la pull request, on teste. Après la fusion sur main, on publie l’image qui a passé les contrôles, avec un tag qui permet de retrouver son commit.

Le deuxième problème concerne les identifiants. Le job demande des droits d’écriture étendus sur GitHub et une commande affiche le jeton Docker. Le masquage du journal peut cacher sa valeur, mais rien ne justifie de l’y envoyer. Nous avons supprimé cet affichage et réservé le jeton à la connexion au registre dans un job séparé. Les scans n’en ont pas besoin.

**Intervenant 2 · 1:25–3:00**

Le troisième problème, c’est qu’un outil de sécurité peut détecter un défaut et laisser passer la livraison. On le voit avec Semgrep. La commande ne demande pas d’échouer quand elle trouve une alerte. Et même si elle échoue, la ligne suivante autorise le pipeline à continuer.

Notre troisième correction traite les deux décisions. Une alerte Semgrep de niveau ERROR fait échouer le scan. Ensuite, le contrôle final vérifie que tous les jobs attendus ont réussi. Si l’un est rouge ou n’a pas tourné, la publication reste fermée.

Si nous devions ajouter un seul nouveau contrôle en priorité, nous choisirions le scan de l’image finale par Trivy. Même avec du code applicatif propre, l’image de base peut embarquer une bibliothèque vulnérable. Nous testerions donc une image contenant un composant signalé comme critique. Le résultat attendu est précis : le scan échoue et aucune étape de publication ne démarre. Enfin, sur une version saine, c’est la même image analysée qui doit arriver au registre. C’est ce lien entre le résultat du contrôle et l’objet livré qui rend la correction vérifiable.

## Mise en place du bonus

Le [workflow corrigé complet](legacy_corrige.yml) est livré sous `audit/` pour la remise. Le fichier d’origine doit rester inactif. Il n’est pas nécessaire de modifier la CI de NexaNotes pour rendre cet exercice.

- **Hypothèses applicatives.** L’exemple vise une application Python avec pytest, un `requirements-dev.txt`, un Dockerfile à la racine et un service HTTP qui répond 200 sur `/health` au port 5000. Adapter ces paramètres au dépôt réel et choisir des routes représentatives de la recette. Un scan passif lancé sur une sonde ne couvre pas toute une API.
- **Protection de main.** Exiger une PR, le contrôle `release-ok` et une revue des changements de workflow par les mainteneurs. Réserver l’environnement GitHub `dockerhub-release` à la branche protégée et y placer `DOCKERHUB_USER` comme variable et `REGISTRY_TOKEN` comme secret, avec le seul droit nécessaire sur `corp/app`. Ne pas recopier ce jeton dans les secrets généraux du dépôt.
- **Image publiée.** Le job publie `docker.io/corp/app:sha-<commit>` et vérifie le SHA-256 de l’archive avant chargement. L’alias `latest` n’est plus alimenté. Prévenir les consommateurs de ce changement et déployer par digest lorsqu’une référence immuable est nécessaire.
- **Vérification avant activation.** En préproduction, vérifier qu’une PR saine passe sans authentification Docker Hub, qu’un contrôle rouge bloque `release-ok`, et qu’un push approuvé publie l’image validée. Ce sont des tests à réaliser chez Corp Apps. Aucun déploiement n’a été effectué pendant cet audit.

**Références.** [Sécurité de GitHub Actions](https://docs.github.com/en/actions/reference/security/secure-use) · [Profondeur du checkout](https://github.com/actions/checkout) · [Options de Semgrep](https://docs.semgrep.dev/cli-reference) · [Scan passif ZAP](https://www.zaproxy.org/docs/docker/baseline-scan/)
