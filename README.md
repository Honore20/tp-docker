# TP Docker : WordPress et MySQL en trois niveaux

## Présentation

Dans le cadre de mon Bachelor SIN à l'EPSI, je déploie un site WordPress avec sa base MySQL dans des conteneurs Docker, en trois niveaux :

1. **Novice** : tout en ligne de commande, sans Compose.
2. **Engineer** : image personnalisée, healthcheck, limite de ressources et secrets dans un `.env`.
3. **Architect** : la pile complète avec Docker Compose et phpMyAdmin.

## Prérequis

- Windows
- WSL2 (j'utilise Ubuntu)
- Docker Desktop avec le backend WSL2

## Niveau 1 : Novice

Le script complet est dans [`niveau1/commandes.sh`](niveau1/commandes.sh). Les mots de passe (`root123`, `pass123`) sont des mots de passe de TP, passés directement avec `-e` comme dans le cours. Je corrige ce point au niveau 2.

### 1. Créer un réseau dédié

```bash
docker network create tp-net
```

Je crée un réseau bridge défini par l'utilisateur. Contrairement au réseau `bridge` par défaut, il fournit une résolution DNS entre conteneurs.

![Création du réseau](screenshots/niveau1/01-network-create.png)

### 2. Lancer MySQL

```bash
docker run -d \
  --name tp-mysql \
  --network tp-net \
  -v tp-db-data:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=root123 \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wpuser \
  -e MYSQL_PASSWORD=pass123 \
  mysql:8.4
```

| Option | Rôle |
|---|---|
| `-d` | lance le conteneur en arrière-plan |
| `--name tp-mysql` | nom fixe, qui sert aussi de nom DNS sur le réseau |
| `--network tp-net` | place le conteneur sur mon réseau |
| `-v tp-db-data:/var/lib/mysql` | volume nommé sur le dossier des données de MySQL |
| `-e MYSQL_ROOT_PASSWORD` | mot de passe administrateur |
| `-e MYSQL_DATABASE` | base créée au premier démarrage |
| `-e MYSQL_USER`, `-e MYSQL_PASSWORD` | compte dédié à WordPress, pour ne pas utiliser root |
| `mysql:8.4` | image avec un tag fixe (version LTS) |

Je ne publie aucun port : seul WordPress a besoin de joindre la base, et il passe par le réseau interne.

![Lancement de MySQL](screenshots/niveau1/02-mysql-run.png)

J'attends que MySQL soit prêt avant de continuer. La ligne qui compte est celle avec `port: 3306` (la première, avec `port: 0`, correspond à l'initialisation).

```bash
docker logs tp-mysql 2>&1 | grep 'ready for connections'
```

`docker logs` affiche la sortie du conteneur, `2>&1` inclut la sortie d'erreur où MySQL écrit, et `grep` ne garde que les lignes utiles.

![MySQL prêt](screenshots/niveau1/03-mysql-logs.png)

### 3 et 4. Lancer WordPress et le connecter à MySQL

```bash
docker run -d \
  --name tp-wordpress \
  --network tp-net \
  -v tp-wp-data:/var/www/html \
  -p 3000:80 \
  -e WORDPRESS_DB_HOST=tp-mysql:3306 \
  -e WORDPRESS_DB_NAME=wordpress \
  -e WORDPRESS_DB_USER=wpuser \
  -e WORDPRESS_DB_PASSWORD=pass123 \
  wordpress:7.2.0-php8.3-apache
```

| Option | Rôle |
|---|---|
| `--network tp-net` | même réseau que MySQL |
| `-v tp-wp-data:/var/www/html` | volume pour les fichiers du site (thèmes, extensions, médias, configuration) |
| `-p 3000:80` | le port 3000 de ma machine renvoie vers le port 80 d'Apache |
| `WORDPRESS_DB_HOST=tp-mysql:3306` | adresse de la base : le nom du conteneur et le port MySQL |
| `WORDPRESS_DB_NAME`, `USER`, `PASSWORD` | mêmes valeurs que côté MySQL |
| `wordpress:7.2.0-php8.3-apache` | tag précis : version de WordPress, de PHP et serveur web |

Ce lancement a échoué deux fois avant de réussir (voir [Erreurs rencontrées](#erreurs-rencontrées)). Voici la commande qui a fonctionné :

![Lancement de WordPress](screenshots/niveau1/10-wordpress-run.png)

```bash
docker ps --filter name=tp-
```

`--filter name=tp-` limite la liste aux conteneurs de ce TP.

![Conteneurs en cours d'exécution](screenshots/niveau1/11-docker-ps.png)

### Comment WordPress trouve MySQL

```bash
docker exec tp-wordpress getent hosts tp-mysql
```

`docker exec` lance une commande dans le conteneur WordPress, et `getent hosts` interroge la résolution de noms. Le nom `tp-mysql` est traduit en adresse IP par le serveur DNS interne de Docker (`127.0.0.11` dans le conteneur), disponible sur les réseaux que l'on crée soi-même. Je n'ai donc jamais à écrire d'adresse IP, qui peut changer quand un conteneur est recréé.

![Résolution DNS interne](screenshots/niveau1/12-dns-interne.png)

```bash
docker volume ls --filter name=tp-
```

Les deux volumes nommés ont été créés automatiquement par les `docker run`.

![Volumes créés](screenshots/niveau1/13-volumes.png)

### 5. Installer WordPress en français

Je vais sur `http://localhost:3000/wp-admin/install.php`.

Choix de la langue :

![Choix de la langue](screenshots/niveau1/14-install-langue.png)

Informations du site et compte administrateur :

![Formulaire d'installation](screenshots/niveau1/15-install-formulaire.png)

Installation terminée :

![Succès de l'installation](screenshots/niveau1/16-install-succes.png)

Connexion :

![Page de connexion](screenshots/niveau1/17-connexion.png)

Tableau de bord :

![Tableau de bord](screenshots/niveau1/18-tableau-de-bord.png)

Les textes du thème restaient en anglais ("Written by", "Comments"). Je les ai corrigés depuis Tableau de bord, Mises à jour, avec le bouton "Mettre à jour les traductions". Les fichiers de traduction sont enregistrés dans le volume `tp-wp-data`.

### 6. Publier un article

Rédaction dans l'éditeur :

![Rédaction de l'article](screenshots/niveau1/19-article-redaction.png)

Article publié :

![Article publié](screenshots/niveau1/20-article-publie.png)

### 7. Arrêter et supprimer les conteneurs

```bash
docker stop tp-wordpress tp-mysql
docker ps -a --filter name=tp-
```

`docker stop` demande aux processus de s'arrêter. `-a` affiche aussi les conteneurs arrêtés.

![Arrêt](screenshots/niveau1/21-stop.png)

![Conteneurs arrêtés](screenshots/niveau1/22-ps-a-arretes.png)

Remarque : MySQL affiche le code `137`, ce qui signifie qu'il a été tué (SIGKILL) avant d'avoir fini de s'arrêter. Les données ont été conservées, mais il est préférable de lui laisser plus de temps (option `-t` de `docker stop`).

```bash
docker rm tp-wordpress tp-mysql
docker ps -a --filter name=tp-
docker volume ls --filter name=tp-
```

`docker rm` supprime les conteneurs. Je n'utilise pas `-v` et je ne supprime pas les volumes : ils restent.

![Suppression](screenshots/niveau1/23-rm.png)

![Plus aucun conteneur](screenshots/niveau1/24-ps-a-supprimes.png)

![Volumes conservés](screenshots/niveau1/25-volumes-conserves.png)

### 8. Relancer avec les mêmes volumes

Je relance les deux commandes `docker run` à l'identique.

![Relance de MySQL](screenshots/niveau1/26-mysql-relance.png)

![Relance de WordPress](screenshots/niveau1/27-wordpress-relance.png)

![Nouveaux conteneurs](screenshots/niveau1/28-ps-apres-relance.png)

Les identifiants des conteneurs sont différents, mais l'article est toujours là :

![Article toujours présent](screenshots/niveau1/29-article-apres-relance.png)

### Pourquoi l'article survit

Ce qu'un conteneur écrit dans sa propre couche disparaît avec `docker rm`. Un volume nommé est géré par Docker en dehors des conteneurs et a son propre cycle de vie. L'article est enregistré dans la base MySQL, donc dans `tp-db-data`. Les fichiers du site sont dans `tp-wp-data`. En remontant ces deux volumes sur de nouveaux conteneurs, je retrouve le site dans le même état.

## Niveau 2 : Engineer

Les fichiers sont [`niveau2/Dockerfile`](niveau2/Dockerfile), [`niveau2/commandes.sh`](niveau2/commandes.sh) et [`.env.example`](.env.example).

### Sortir les mots de passe des commandes

Avant (niveau 1) :

```bash
docker run -d \
  --name tp-mysql \
  -e MYSQL_ROOT_PASSWORD=root123 \
  -e MYSQL_PASSWORD=pass123 \
  ...
```

Après (niveau 2) :

```bash
docker run -d \
  --name tp-mysql \
  --env-file .env \
  ...
```

C'est mieux pour trois raisons :

- les secrets n'apparaissent plus dans les commandes, donc ni dans les scripts ni dans les captures ;
- ils ne sont plus enregistrés dans l'historique bash ;
- le fichier `.env` est listé dans `.gitignore`, donc il n'est pas publié. Seul `.env.example`, sans vraies valeurs, est dans le dépôt.

![Contenu de .env.example](screenshots/niveau2/01-env-example.png)

`git check-ignore -v` indique quelle règle fait ignorer le fichier :

![.env ignoré par git](screenshots/niveau2/02-env-ignore.png)

Limites à connaître :

- J'ai conservé les mots de passe du niveau 1, car MySQL n'applique ces variables qu'à la création de la base et le volume `tp-db-data` existe déjà. Comme ils sont visibles plus haut, il faudrait les changer pour un vrai déploiement.
- Les variables restent lisibles avec `docker inspect` par quiconque a accès au démon Docker.
- Le même `.env` est donné aux deux conteneurs, donc WordPress reçoit aussi le mot de passe root. Ce point est [corrigé au niveau 3](#correction--wordpress-ne-reçoit-plus-le-mot-de-passe-root).

### Le Dockerfile

```dockerfile
FROM wordpress:7.2.0-php8.3-apache

HEALTHCHECK --interval=15s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fsS -o /dev/null http://localhost/wp-login.php || exit 1
```

| Élément | Rôle |
|---|---|
| `FROM` | image officielle avec un tag fixe |
| `--interval=15s` | un test toutes les 15 secondes |
| `--timeout=5s` | un test trop long compte comme un échec |
| `--start-period=30s` | les échecs pendant le démarrage ne comptent pas |
| `--retries=3` | trois échecs de suite rendent le conteneur `unhealthy` |
| `curl -fsS -o /dev/null` | `-f` échoue sur une erreur HTTP, `-sS` n'affiche que les erreurs, la page est jetée |
| `wp-login.php` | page qui passe par Apache, PHP et la base de données |
| `exit 1` | code qui signale un échec à Docker |

Avant d'écrire le healthcheck, je vérifie que `curl` existe dans l'image (`--rm` supprime le conteneur de test) :

```bash
docker run --rm wordpress:7.2.0-php8.3-apache which curl
```

![curl présent dans l'image](screenshots/niveau2/03-curl-present.png)

### Construire et lancer

Je supprime d'abord les conteneurs du niveau 1 pour libérer les noms et le port. Les volumes sont conservés. `-t 30` laisse 30 secondes à chaque conteneur pour s'arrêter.

```bash
docker stop -t 30 tp-wordpress tp-mysql && docker rm tp-wordpress tp-mysql
```

![Suppression des conteneurs du niveau 1](screenshots/niveau2/04-nettoyage-niveau1.png)

```bash
docker build -t tp-wordpress-custom:1.0 niveau2
```

`-t` donne un nom et une version à l'image, et `niveau2` est le dossier qui contient le Dockerfile.

![Construction de l'image](screenshots/niveau2/05-build.png)

```bash
docker run -d \
  --name tp-mysql \
  --network tp-net \
  -v tp-db-data:/var/lib/mysql \
  --env-file .env \
  --restart unless-stopped \
  --stop-timeout 30 \
  mysql:8.4
```

![MySQL avec .env](screenshots/niveau2/06-mysql-run.png)

```bash
docker run -d \
  --name tp-wordpress \
  --network tp-net \
  -v tp-wp-data:/var/www/html \
  -p 3000:80 \
  --env-file .env \
  --restart unless-stopped \
  --memory 512m \
  tp-wordpress-custom:1.0
```

| Option | Rôle |
|---|---|
| `--env-file .env` | charge les variables depuis le fichier |
| `--restart unless-stopped` | redémarrage automatique (voir plus bas) |
| `--stop-timeout 30` | délai accordé à MySQL avant l'arrêt forcé |
| `--memory 512m` | WordPress ne peut pas dépasser 512 Mo de mémoire |

![WordPress avec l'image personnalisée](screenshots/niveau2/07-wordpress-run.png)

### Statut healthy

```bash
docker ps --filter name=tp-
docker inspect --format '{{json .State.Health}}' tp-wordpress | python3 -m json.tool
```

La colonne `STATUS` affiche `(healthy)`, et `docker inspect` détaille l'historique des tests (`ExitCode` à 0). `--format` extrait seulement la partie utile, et `python3 -m json.tool` l'indente. Le healthcheck signale un problème mais ne redémarre pas le conteneur à lui seul.

![docker ps avec le statut healthy](screenshots/niveau2/08-docker-ps.png)

![docker inspect du healthcheck](screenshots/niveau2/09-inspect-health.png)

### Limite mémoire

```bash
docker inspect --format '{{.Name}} restart={{.HostConfig.RestartPolicy.Name}} memoire={{.HostConfig.Memory}} stop-timeout={{.Config.StopTimeout}}' tp-wordpress tp-mysql
docker stats --no-stream tp-wordpress tp-mysql
```

`536870912` octets correspondent à 512 x 1024 x 1024, soit 512 Mo. `docker stats --no-stream` prend une seule mesure au lieu d'un affichage continu, et montre la limite `512MiB` pour WordPress. MySQL n'a pas de limite : il peut utiliser toute la mémoire allouée à Docker.

![Limites et restart policy](screenshots/niveau2/10-inspect-limites.png)

![docker stats](screenshots/niveau2/11-docker-stats.png)

### Le réseau

```bash
docker network inspect tp-net
```

![docker network inspect](screenshots/niveau2/12-network-inspect.png)

| Champ | Valeur | Signification |
|---|---|---|
| `Driver` | `bridge` | réseau virtuel local à la machine |
| `Subnet` | `172.20.0.0/16` | plage d'adresses du réseau |
| `Gateway` | `172.20.0.1` | passerelle vers l'extérieur |
| `tp-mysql` | `172.20.0.2` | adresse de la base |
| `tp-wordpress` | `172.20.0.3` | adresse de WordPress |

Ces adresses sont attribuées automatiquement et peuvent changer. C'est pourquoi WordPress utilise le nom `tp-mysql`.

Le site fonctionne avec la nouvelle image, et l'article est toujours là :

![Article affiché avec l'image personnalisée](screenshots/niveau2/13-article.png)

### Arrêt propre de MySQL (amélioration par rapport au niveau 1)

Au niveau 1, MySQL s'était arrêté avec le code `137` (tué de force). Avec `--stop-timeout 30`, `docker stop` lui laisse le temps de fermer la base, et les deux conteneurs sortent avec le code `0`.

```bash
docker stop tp-wordpress tp-mysql
docker ps -a --filter name=tp-
docker start tp-mysql tp-wordpress
```

![Arrêt](screenshots/niveau2/14-stop.png)

![Code de sortie 0](screenshots/niveau2/15-ps-a-arret-propre.png)

![Redémarrage](screenshots/niveau2/16-start.png)

### Restart policy : pourquoi unless-stopped

Un site web doit revenir seul après un crash ou après un redémarrage de Docker Desktop, sauf si je l'ai arrêté volontairement. C'est le comportement de `unless-stopped`. `on-failure` ne relance qu'après un code de sortie différent de 0, et ne relance pas les conteneurs au redémarrage du démon Docker.

Pour le vérifier, je simule un arrêt inattendu en terminant le processus principal depuis l'intérieur du conteneur :

```bash
docker exec tp-wordpress sh -c 'kill 1'
docker inspect --format 'redemarrages={{.RestartCount}} etat={{.State.Status}}' tp-wordpress
docker ps --filter name=tp-
```

![Arrêt du processus principal](screenshots/niveau2/17-crash-simule.png)

![Le conteneur a été relancé](screenshots/niveau2/18-redemarrage-auto.png)

![De nouveau healthy](screenshots/niveau2/19-ps-apres-redemarrage.png)


## Niveau 3 : Architect

Les fichiers sont [`compose.yaml`](compose.yaml), [`niveau3/commandes.sh`](niveau3/commandes.sh), [`niveau2/Dockerfile`](niveau2/Dockerfile) (réutilisé tel quel) et [`.env.example`](.env.example).

Le fichier `compose.yaml` est à la racine du dépôt : Compose y lit automatiquement le `.env` placé à côté.

| Service | Image | Accès depuis ma machine |
|---|---|---|
| `mysql` | `mysql:8.4` | aucun |
| `wordpress` | `tp-wordpress-custom:1.0` | `http://localhost:3000` |
| `phpmyadmin` | `phpmyadmin:5.2.3-apache` | `http://localhost:8081` |

### Réutiliser les volumes des niveaux précédents

```yaml
volumes:
  tp-db-data:
    external: true
  tp-wp-data:
    external: true
```

J'ai choisi de déclarer les deux volumes en `external` pour garder le site et l'article créés au niveau 1. Sans cela, Compose créerait deux nouveaux volumes vides, préfixés par le nom du projet (`tp-docker_tp-db-data`), et il faudrait réinstaller WordPress.

Conséquences :

- Compose ne crée pas un volume `external` : sur une machine neuve, il faut d'abord lancer `docker volume create tp-db-data` et `docker volume create tp-wp-data`.
- Compose ne le supprime pas non plus, même avec `docker compose down -v` : les données sont protégées d'une suppression accidentelle de la pile.

### Correction : WordPress ne reçoit plus le mot de passe root

C'est la correction du point signalé au niveau 2, où les deux conteneurs recevaient tout le fichier `.env`. Ici, je n'utilise plus `--env-file` : chaque service liste uniquement les variables dont il a besoin, et Compose remplace `${...}` par les valeurs du `.env`.

```yaml
  mysql:
    environment:
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}

  wordpress:
    environment:
      WORDPRESS_DB_HOST: mysql:3306
      WORDPRESS_DB_NAME: ${WORDPRESS_DB_NAME}
      WORDPRESS_DB_USER: ${WORDPRESS_DB_USER}
      WORDPRESS_DB_PASSWORD: ${WORDPRESS_DB_PASSWORD}
```

phpMyAdmin ne reçoit aucun identifiant : je les saisis sur la page de connexion.

### Ce qu'apporte le fichier compose

| Élément | Rôle |
|---|---|
| `healthcheck` sur `mysql` | `mysqladmin ping` en TCP indique quand le serveur répond |
| `depends_on` avec `service_healthy` | WordPress et phpMyAdmin attendent que MySQL soit prêt, au lieu de la boucle d'attente du niveau 2 |
| `build: ./niveau2` | construit mon image personnalisée, avec son healthcheck |
| `restart: unless-stopped` | même politique qu'au niveau 2 |
| `mem_limit: 512m` | même limite mémoire qu'au niveau 2 |
| `stop_grace_period: 30s` | laisse à MySQL le temps de s'arrêter proprement |
| `127.0.0.1:8081:80` | phpMyAdmin n'est joignable que depuis ma machine, pas depuis le réseau local |

Compose crée aussi son propre réseau, `tp-docker_default`, où les services se joignent par leur nom. WordPress utilise donc `mysql:3306`.

### Lancer la pile

Je supprime d'abord les conteneurs du niveau 2 : ils occupent le port 3000, et deux serveurs MySQL ne doivent pas utiliser le même volume en même temps.

```bash
docker stop -t 30 tp-wordpress tp-mysql && docker rm tp-wordpress tp-mysql
```

![Suppression des conteneurs du niveau 2](screenshots/niveau3/01-nettoyage-niveau2.png)

```bash
docker compose --progress plain up -d --build --wait
```

`--build` construit l'image, `--wait` attend que les services soient démarrés et en bonne santé, et `--progress plain` affiche le détail en texte simple.

![Démarrage de la pile](screenshots/niveau3/02-compose-up.png)

### MySQL sans aucun port publié

Le service `mysql` n'a pas de section `ports:`.

```bash
docker compose ps --format 'table {{.Service}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}'
```

Pour `mysql`, la colonne `PORTS` affiche `3306/tcp, 33060/tcp` sans flèche `->` : ces ports ne sont pas publiés sur la machine. Pour les deux autres services, la flèche montre le port publié.

![docker compose ps](screenshots/niveau3/03-compose-ps.png)

Test de connexion depuis l'hôte, avec la redirection `/dev/tcp` de bash :

```bash
timeout 3 bash -c '</dev/tcp/127.0.0.1/3306' && echo 'port 3306 ouvert' || echo 'connexion à 127.0.0.1:3306 impossible'
```

La connexion est refusée :

![Connexion au port 3306 refusée](screenshots/niveau3/04-port-3306-ferme.png)

### Vérifier les variables de WordPress

```bash
docker compose exec -T wordpress sh -c 'env | cut -d= -f1 | grep -E "MYSQL|WORDPRESS_DB" | sort'
```

`cut -d= -f1` n'affiche que les noms des variables, jamais leurs valeurs. Il n'y a aucune variable `MYSQL_`, donc pas de `MYSQL_ROOT_PASSWORD` dans le conteneur WordPress.

![Variables du conteneur WordPress](screenshots/niveau3/05-variables-wordpress.png)

### Les volumes utilisés

```bash
docker compose config --volumes && docker volume ls --filter name=tp-
```

La pile utilise bien les volumes `tp-db-data` et `tp-wp-data`, et aucun volume préfixé n'a été créé.

![Volumes réutilisés](screenshots/niveau3/06-volumes.png)

### phpMyAdmin

Sur `http://localhost:8081`, je me connecte avec le compte de WordPress (`wpuser`), et non avec root.

![Connexion à phpMyAdmin](screenshots/niveau3/07-phpmyadmin-connexion.png)

Dans la table `wp_posts`, la ligne d'`ID` 5 est mon article, "Mon article persistant du TP Docker", au statut `publish`. La ligne 7, de même titre avec le statut `inherit`, est une révision enregistrée par WordPress.

![Table wp_posts avec l'article](screenshots/niveau3/08-wp-posts.png)

Le même article est affiché par le site :

![Article affiché par la pile Compose](screenshots/niveau3/09-article.png)

### Arrêter la pile

```bash
docker compose down
```

Cette commande supprime les conteneurs et le réseau du projet. Les volumes restent.

## Erreurs rencontrées

Ces deux erreurs se sont produites au niveau 1.

### Erreur 1 : le port 3000 est déjà utilisé

**Commande** : le `docker run` de WordPress avec `-p 3000:80`.

**Message** : `Bind for 0.0.0.0:3000 failed: port is already allocated`

![Port déjà alloué](screenshots/niveau1/04-wordpress-run-port-occupe.png)

**Cause** : un conteneur d'un autre de mes projets publiait déjà le port 3000. Un port de la machine ne peut être publié que par un seul conteneur. On peut identifier le responsable avec `docker ps --filter publish=3000`.

![Port 3000 en écoute](screenshots/niveau1/05-port-3000-verification.png)

Le conteneur `tp-wordpress` a tout de même été créé, mais il n'a pas démarré (état `Created`) :

![État après l'erreur](screenshots/niveau1/06-etat-apres-erreur.png)

**Correction** : j'ai arrêté l'autre conteneur avec `docker stop`, puis vérifié que le port était libre.

![Port libéré](screenshots/niveau1/07-port-3000-libre.png)

### Erreur 2 : le nom du conteneur est déjà pris

**Commande** : la même commande `docker run`, relancée telle quelle.

**Message** : `Conflict. The container name "/tp-wordpress" is already in use`

![Nom déjà utilisé](screenshots/niveau1/08-wordpress-run-nom-deja-pris.png)

**Cause** : le conteneur créé lors de la première tentative existait toujours. Un nom de conteneur est unique, même si le conteneur n'est pas démarré.

**Correction** : je supprime l'ancien conteneur avec `docker rm`, puis je relance la commande, qui réussit.

![Suppression de l'ancien conteneur](screenshots/niveau1/09-wordpress-rm.png)

![Lancement réussi](screenshots/niveau1/10-wordpress-run.png)

## Conclusion

Ce TP m'a appris qu'un conteneur est jetable et que ce qui compte doit vivre dans un volume : mon article a survécu à la suppression des conteneurs puis au passage à Compose. J'ai aussi compris que les conteneurs d'un même réseau se trouvent par leur nom, et qu'une base de données n'a pas besoin de publier de port. Un conteneur démarré n'est pas forcément prêt, d'où l'intérêt des healthchecks. Enfin, mettre les mots de passe dans un `.env` ne suffit pas : chaque service ne doit recevoir que ce dont il a besoin.
