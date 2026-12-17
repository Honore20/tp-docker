# Image WordPress avec un tag fixe
FROM wordpress:7.2.0-php8.3-apache

# Vérifie qu'Apache et PHP répondent et que la base est joignable :
# wp-login.php renvoie une erreur HTTP 500 si MySQL est inaccessible.
HEALTHCHECK --interval=15s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fsS -o /dev/null http://localhost/wp-login.php || exit 1
