# Image WordPress avec un tag fixe
FROM wordpress:7.2.0-php8.3-apache

# Métadonnées : permettent d'identifier l'image avec docker image inspect
LABEL org.opencontainers.image.authors="AVEKOR Honoré" \
      org.opencontainers.image.version="1.0" \
      org.opencontainers.image.title="tp-wordpress-custom"

# En-tête HTTP ajouté par Apache à toutes les réponses : permet d'identifier
# l'image qui sert le site avec curl -I.
RUN a2enmod headers \
 && echo 'Header set X-TP-Image "tp-wordpress-custom:1.0"' > /etc/apache2/conf-available/tp-image.conf \
 && a2enconf tp-image

# Vérifie qu'Apache et PHP répondent et que la base est joignable :
# wp-login.php renvoie une erreur HTTP 500 si MySQL est inaccessible.
HEALTHCHECK --interval=15s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fsS -o /dev/null http://localhost/wp-login.php || exit 1
