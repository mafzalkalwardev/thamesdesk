#!/bin/bash
set -euo pipefail
test "$EUID" = 0
umask 077
dir=/etc/indus-london
cfg=$dir/wg.conf
site=/etc/nginx/sites-enabled/indus-london
for cmd in htpasswd curl docker ip nsenter wg wg-quick python3 nginx openssl systemctl; do command -v "$cmd" >/dev/null; done
test "$(stat -c %u:%a "$cfg")" = 0:600
python3 validate.py "$cfg" >/dev/null
test -s /etc/letsencrypt/live/indus-london.89.168.127.135.nip.io/fullchain.pem
test ! -e "$site" && test ! -L "$site" || exit 1
test ! -e "$dir/login.password"
test ! -e /etc/systemd/system/indus-london.service
if docker volume inspect london-profile >/dev/null 2>&1; then echo 'Profile already exists'; exit 1; fi
test -z "$(docker ps -aq --filter 'name=^/indus-london$')"
test "$(getent group www-data | cut -d: -f3)" = 33
nginx -t
install -d -m 750 -g www-data "$dir"
install -d -m 700 /opt/indus-london
install -m 644 start.sh validate.py Dockerfile desktop.sh /opt/indus-london/
docker build -t indus-london:local /opt/indus-london
openssl rand -hex 24 > "$dir/login.password"
htpasswd -iBc -C 12 "$dir/htpasswd" london < "$dir/login.password"
chgrp www-data "$dir/htpasswd"
chmod 640 "$dir/htpasswd"
install -m 644 indus-london.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now indus-london.service
for i in {1..120}; do
    if curl -fsS --unix-socket /run/indus-london/browser.sock http://localhost/vnc.html >/dev/null 2>&1; then break; fi
    sleep 1
done
curl -fsS --unix-socket /run/indus-london/browser.sock http://localhost/vnc.html >/dev/null
install -m 644 london.nginx "$site"
if ! nginx -t || ! systemctl reload nginx; then unlink "$site"; exit 1; fi
echo 'https://indus-london.89.168.127.135.nip.io/vnc.html (user london)'
