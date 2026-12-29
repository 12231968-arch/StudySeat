#!/bin/sh
set -eu
port=${PORT:-8080}
case "$port" in ''|*[!0-9]*) echo "Invalid server port" >&2; exit 1 ;; esac
[ "$port" -gt 0 ] && [ "$port" -le 65535 ]
printf 'Listen %s\n' "$port" > /etc/apache2/ports.conf
sed -i "s/<VirtualHost \\*:80>/<VirtualHost *:$port>/" /etc/apache2/sites-available/000-default.conf

# A newly provisioned MySQL service may still be starting.
attempt=0
until php /var/www/studyseat-private/setup.php; do
    attempt=$((attempt + 1))
    if [ "$attempt" -ge 18 ]; then exit 1; fi
    sleep 4
done
exec apache2-foreground
