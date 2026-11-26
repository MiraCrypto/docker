# hadolint ignore=DL3006
FROM php-base

ARG WP_BRANCH=7.1

COPY resolve-wp-version.php verify-wp-checksums.php /tmp/

WORKDIR /tmp
RUN set -eu \
    && WP_VERSION="$(php /tmp/resolve-wp-version.php "${WP_BRANCH}")" \
    && echo "Resolved WordPress branch ${WP_BRANCH} -> ${WP_VERSION}" \
    && rm -rf /var/www/html \
    && curl -fsSLo /tmp/wordpress.tar.gz "https://wordpress.org/wordpress-${WP_VERSION}.tar.gz" \
    && tar -xzf /tmp/wordpress.tar.gz -C /var/www \
    && mv /var/www/wordpress /var/www/html \
    && rm -f /tmp/wordpress.tar.gz \
    && php /tmp/verify-wp-checksums.php "${WP_VERSION}" /var/www/html \
    && rm -f /tmp/resolve-wp-version.php /tmp/verify-wp-checksums.php \
    && chown -R root:root /var/www/html \
    && chown -R www-data:www-data /var/www/html/wp-content \
    && apache2ctl -t

WORKDIR /var/www/html
