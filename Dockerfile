FROM php:8.4-apache-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends libpng-dev \
    && docker-php-ext-install pdo_mysql gd \
    && php -r 'exit(extension_loaded("curl") && function_exists("imagepng") ? 0 : 1);' \
    && rm -rf /var/lib/apt/lists/* \
    && cp "$PHP_INI_DIR/php.ini-production" "$PHP_INI_DIR/php.ini" \
    && printf '%s\n' 'expose_php=Off' 'display_errors=Off' 'log_errors=On' > "$PHP_INI_DIR/conf.d/studyseat.ini"

# Only the public API is in Apache's document root.
COPY server/www/studyseat/index.php /var/www/html/studyseat/index.php
COPY server/studyseat-private/ /var/www/studyseat-private/
COPY server/railway/environment.php /var/www/studyseat-private/config.php
COPY server/railway/mail.php /var/www/studyseat-private/email.php
COPY server/railway/start.sh /usr/local/bin/start-studyseat
RUN echo '<?php require __DIR__."/studyseat/index.php";' > /var/www/html/index.php
CMD ["sh", "/usr/local/bin/start-studyseat"]
