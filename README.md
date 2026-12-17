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

## Erreurs rencontrées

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
