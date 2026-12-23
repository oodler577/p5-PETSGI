#!/bin/bash
# Optional reference-server HTTPS configuration. No HTTP redirect.
# Obtain the petsgi.org certificate first (certbot certonly --webroot).
set -euo pipefail
conf=/etc/apache2/sites-available/petsgi.conf
sslconf=/etc/apache2/sites-available/petsgi-ssl.conf
cert=/etc/letsencrypt/live/petsgi.org
test -s "$cert/fullchain.pem" && test -s "$cert/privkey.pem"
test "$(grep -c '^<VirtualHost \*:80>$' "$conf")" = 1
test "$(grep -c '^</VirtualHost>$' "$conf")" = 1
grep -q 'ServerAlias petsgi.org' "$conf"
# Copy the reference site configuration, changing only the listener/name and
# enabling TLS. Do not rewrite or redirect the existing port-80 vhost.
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
sed -e 's/^<VirtualHost \*:80>$/<VirtualHost *:443>/' \
    -e 's/^    ServerName .*/    ServerName petsgi.org/' \
    -e '/^    ServerAlias petsgi.org$/d' \
    -e "/^    ServerName petsgi.org$/a\\    SSLEngine on\n    SSLCertificateFile $cert/fullchain.pem\n    SSLCertificateKeyFile $cert/privkey.pem" \
    "$conf" > "$tmp"
if test -e "$sslconf" && ! cmp -s "$tmp" "$sslconf"; then
    echo "Existing TLS configuration differs; inspect and update manually." >&2
    exit 1
fi
install -m 644 "$tmp" "$sslconf"
a2enmod ssl
a2ensite petsgi-ssl
if ! apache2ctl configtest; then
    a2dissite petsgi-ssl
    exit 1
fi
systemctl reload apache2
# Certbot's webroot renewal needs a reload to serve the refreshed certificate.
install -d -m 755 /etc/letsencrypt/renewal-hooks/deploy
printf '#!/bin/sh\nset -e\ncase " ${RENEWED_DOMAINS:-} " in\n  *" petsgi.org "*) systemctl reload apache2 ;;\nesac\n' > /etc/letsencrypt/renewal-hooks/deploy/petsgi-apache-reload
chmod 755 /etc/letsencrypt/renewal-hooks/deploy/petsgi-apache-reload
