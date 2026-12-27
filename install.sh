#!/bin/bash
set -euo pipefail
trap 'echo "ThamesDesk stopped at line $LINENO. No login issued." >&2' ERR
test "$EUID" = 0
umask 077
for cmd in curl docker ip nsenter wg wg-quick python3 nginx openssl systemctl flock; do
    command -v "$cmd" >/dev/null || { echo "Missing command: $cmd"; exit 1; }
done
exec 9>/run/thamesdesk-install.lock
flock -n 9
domain=${THAMESDESK_HOST:-}
vps_ip=${THAMESDESK_IP:-}
if test -z "$domain" || test "$domain" = your-domain.example.com; then
    echo "Set THAMESDESK_HOST to the HTTPS hostname (for example your-domain.example.com)"
    exit 1
fi
if test -z "$vps_ip" || test "$vps_ip" = '<YOUR_VPS_IP>'; then
    echo "Set THAMESDESK_IP to this VPS public IPv4 address"
    exit 1
fi
[[ "$domain" =~ ^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$ ]] || { echo "Invalid THAMESDESK_HOST"; exit 1; }
python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$vps_ip" >/dev/null || { echo "Invalid THAMESDESK_IP"; exit 1; }
dir=/etc/thamesdesk
site=/etc/nginx/sites-enabled/thamesdesk
cert=/etc/letsencrypt/live/$domain
web=/var/www/thamesdesk-acme
test -d /etc/nginx/sites-enabled
test "$(getent group www-data | cut -d: -f3)" = 33
getent ahostsv4 "$domain" | awk -v ip="$vps_ip" '$1==ip{ok=1} END{exit !ok}'
nginx -t
docker info >/dev/null
for script in *.sh; do bash -n "$script"; done
python3 -m unittest -v
python3 validate.py wg.conf >/dev/null
test ! -L "$site"
if ! test -f "$dir/managed"; then
    for path in "$site" "$dir" /opt/thamesdesk /etc/systemd/system/thamesdesk.service; do test ! -e "$path"; done
    test -z "$(docker ps -aq --filter 'name=^/thamesdesk$')"
    if docker volume inspect thamesdesk-profile >/dev/null 2>&1; then echo 'Profile already exists'; exit 1; fi
    if nginx -T 2>/dev/null | grep -F "$domain" >/dev/null; then echo 'Existing hostname in use'; exit 1; fi
    install -d -m 750 -g www-data "$dir"
    touch "$dir/managed"
fi
if test -e "$dir/wg.conf"; then cmp -s wg.conf "$dir/wg.conf" || { echo "Different profile already installed"; exit 1; }; fi
install -m 600 wg.conf "$dir/wg.conf"
install -d -m 700 /opt/thamesdesk
install -m 644 start.sh chromium-seccomp.json validate.py Dockerfile desktop.sh /opt/thamesdesk/
if ! systemctl is-active --quiet thamesdesk; then
    docker build -t thamesdesk:local /opt/thamesdesk
    bash /opt/thamesdesk/start.sh --probe
    install -m 644 thamesdesk.service /etc/systemd/system/
    systemctl daemon-reload
    systemctl enable --now thamesdesk.service
fi
if ! test -s "$dir/login.password"; then openssl rand -hex 20 > "$dir/login.password"; fi
printf 'london:%s\n' "$(openssl passwd -6 -stdin < "$dir/login.password")" > "$dir/htpasswd"
chgrp www-data "$dir/htpasswd"
chmod 640 "$dir/htpasswd"
for i in {1..150}; do
    if curl -fsS --max-time 2 --unix-socket /run/thamesdesk/browser.sock http://localhost/vnc.html >/dev/null 2>&1 && docker exec thamesdesk pgrep -x chromium >/dev/null; then break; fi
    sleep 1
done
docker exec thamesdesk pgrep -x chromium >/dev/null
docker exec thamesdesk python3 -c 'import socket; s=socket.create_connection(("127.0.0.1",5900),5); assert s.recv(12).startswith(b"RFB ")'
curl -fsS --unix-socket /run/thamesdesk/browser.sock http://localhost/vnc.html >/dev/null
install -d -m 755 "$web" "$web/.well-known" "$web/.well-known/acme-challenge"
cat > http.nginx <<EOF
server {
    listen 80;
    server_name $domain;
    location ^~ /.well-known/acme-challenge/ { root $web; }
    location / { return 301 https://$domain\$request_uri; }
}
EOF
activate() {
    if test -e "$site"; then cp "$site" old.site; fi
    install -m 644 "$1" "$site"
    if ! nginx -t || ! systemctl reload nginx; then
        if test -f old.site; then cp old.site "$site"; else unlink "$site"; fi
        return 1
    fi
}
if ! test -s "$cert/fullchain.pem"; then
    command -v certbot >/dev/null || { echo "Certbot required for HTTPS"; exit 1; }
    activate http.nginx
    certbot certonly --non-interactive --webroot -w "$web" -d "$domain" --cert-name "$domain" --deploy-hook 'nginx -t && systemctl reload nginx'
fi
domain_regex=$(printf '%s\n' "$domain" | sed 's/\./[.]/g')
sed -e "s/your-domain\\[\\.\\]example\\[\\.\\]com/${domain_regex}/g" -e "s/your-domain\\.example\\.com/${domain}/g" thamesdesk.nginx > https.nginx
cat http.nginx https.nginx > final.nginx
activate final.nginx
url=https://$domain/vnc.html
check=(curl --noproxy '*' --resolve "$domain:443:127.0.0.1" --max-time 10 -sS -o /dev/null -w '%{http_code}')
test "$("${check[@]}" "$url")" = 401
test "$(printf 'user = "london:%s"\n' "$(cat "$dir/login.password")" | "${check[@]}" -K - "$url")" = 200
echo "ThamesDesk $url"
echo "Username: london"
printf 'Password: '
cat "$dir/login.password"
