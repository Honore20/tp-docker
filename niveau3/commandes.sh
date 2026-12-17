#!/usr/bin/env bash
# Niveau 3 : la pile complète avec Docker Compose.
# À lancer depuis la racine du dépôt, après avoir créé .env à partir de .env.example.
# Les conteneurs du niveau 2 doivent avoir été supprimés.
set -e

# Les volumes sont "external" : Compose ne les crée pas. Sans effet s'ils existent déjà.
docker volume create tp-db-data
docker volume create tp-wp-data

docker compose up -d --build --wait

# Vérifications
docker compose ps
timeout 3 bash -c '</dev/tcp/127.0.0.1/3306' && echo 'port 3306 ouvert' || echo 'connexion à 127.0.0.1:3306 impossible'
docker compose exec -T wordpress sh -c 'env | cut -d= -f1 | grep -E "MYSQL|WORDPRESS_DB" | sort'
