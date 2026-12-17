#!/usr/bin/env bash
# Niveau 1 : WordPress + MySQL en ligne de commande, sans Compose.
# Mots de passe de TP volontairement simples (le passage au .env se fait au niveau 2).
set -e

# 1. Réseau dédié
docker network create tp-net

# 2. MySQL avec volume nommé
docker run -d \
  --name tp-mysql \
  --network tp-net \
  -v tp-db-data:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=root123 \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wpuser \
  -e MYSQL_PASSWORD=pass123 \
  mysql:8.4

# Attendre que MySQL écoute sur le port 3306
until docker logs tp-mysql 2>&1 | grep -q "ready for connections.*port: 3306"; do sleep 2; done

# 3 et 4. WordPress, relié à MySQL par le nom du conteneur
lancer_wordpress() {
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
}
lancer_wordpress

docker ps --filter name=tp-
docker exec tp-wordpress getent hosts tp-mysql
docker volume ls --filter name=tp-

# 5 et 6. Installation et article : dans le navigateur
read -rp "Installer WordPress sur http://localhost:3000, publier un article, puis Entrée "

# 7. Arrêt et suppression des conteneurs (les volumes restent)
docker stop tp-wordpress tp-mysql
docker ps -a --filter name=tp-
docker rm tp-wordpress tp-mysql
docker ps -a --filter name=tp-
docker volume ls --filter name=tp-

# 8. Relance avec les mêmes volumes
docker run -d \
  --name tp-mysql \
  --network tp-net \
  -v tp-db-data:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=root123 \
  -e MYSQL_DATABASE=wordpress \
  -e MYSQL_USER=wpuser \
  -e MYSQL_PASSWORD=pass123 \
  mysql:8.4
lancer_wordpress
docker ps --filter name=tp-
