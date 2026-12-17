#!/usr/bin/env bash
# Niveau 2 : image personnalisée, healthcheck, restart policy, limite mémoire, .env.
# À lancer depuis la racine du dépôt, après avoir créé .env à partir de .env.example.
# Les conteneurs du niveau 1 doivent avoir été supprimés.
set -e

docker network inspect tp-net >/dev/null 2>&1 || docker network create tp-net

docker build -t tp-wordpress-custom:1.0 niveau2

docker run -d \
  --name tp-mysql \
  --network tp-net \
  -v tp-db-data:/var/lib/mysql \
  --env-file .env \
  --restart unless-stopped \
  --stop-timeout 30 \
  mysql:8.4

until docker logs tp-mysql 2>&1 | grep -q "ready for connections.*port: 3306"; do sleep 2; done

docker run -d \
  --name tp-wordpress \
  --network tp-net \
  -v tp-wp-data:/var/www/html \
  -p 3000:80 \
  --env-file .env \
  --restart unless-stopped \
  --memory 512m \
  tp-wordpress-custom:1.0

until [ "$(docker inspect -f '{{.State.Health.Status}}' tp-wordpress)" = healthy ]; do sleep 3; done

# Vérifications
docker ps --filter name=tp-
docker inspect --format '{{json .State.Health}}' tp-wordpress
docker inspect --format '{{.Name}} restart={{.HostConfig.RestartPolicy.Name}} memoire={{.HostConfig.Memory}} stop-timeout={{.Config.StopTimeout}}' tp-wordpress tp-mysql
docker stats --no-stream tp-wordpress tp-mysql
docker network inspect tp-net

# Arrêt propre puis redémarrage
docker stop tp-wordpress tp-mysql
docker ps -a --filter name=tp-
docker start tp-mysql tp-wordpress

# Simulation d'un crash pour observer la restart policy
until [ "$(docker inspect -f '{{.State.Health.Status}}' tp-wordpress)" = healthy ]; do sleep 3; done
docker exec tp-wordpress sh -c 'kill 1'
sleep 8
docker inspect --format 'redemarrages={{.RestartCount}} etat={{.State.Status}}' tp-wordpress
