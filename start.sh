#!/bin/bash
set -euo pipefail
cd /opt/thamesdesk
cfg=/etc/thamesdesk/wg.conf
settings=$(python3 validate.py "$cfg")
read -ra parts <<< "$settings"
name=thamesdesk
gate=/run/thamesdesk
mkdir -m 750 -p "$gate"
chgrp www-data "$gate"
rm -f "$gate/ready" "$gate/browser.sock"
umask 022
printf 'nameserver %s\n' "${parts[@]:1}" > "$gate/resolv.conf"
if docker inspect "$name" >/dev/null 2>&1; then
    test "$(docker inspect -f '{{index .Config.Labels "app"}}' "$name")" = thamesdesk
    docker rm -f "$name"
fi
cid=$(docker run -d --label app=thamesdesk --rm --name "$name" --network none --memory 1600m --cpus 1.5 --pids-limit 512 --shm-size=256m -v "$gate/resolv.conf:/etc/resolv.conf:ro" -v "$gate:/run/gate" -v thamesdesk-profile:/home/desk thamesdesk:local)
cleanup() { docker stop "$cid" >/dev/null 2>&1 || true; }
trap cleanup EXIT
pid=$(docker inspect -f '{{.State.Pid}}' "$cid")
test "$pid" -gt 1
ip link add ilon0 type wireguard
trap 'ip link del ilon0; cleanup' EXIT
ip link set ilon0 netns "$pid"
trap cleanup EXIT
endpoint=$(getent ahostsv4 uk-lon.prod.surfshark.com | awk 'NR==1 {print $1}')
test -n "$endpoint"
ns=(nsenter -t "$pid" -n)
"${ns[@]}" wg setconf ilon0 <(wg-quick strip "$cfg" | sed "s/uk-lon[.]prod[.]surfshark[.]com/$endpoint/")
"${ns[@]}" ip addr add "${parts[0]}" dev ilon0
"${ns[@]}" ip link set ilon0 mtu 1280 up
"${ns[@]}" ip route add default dev ilon0
country=$(docker exec "$cid" curl -4fsS --retry 2 --max-time 12 https://ipinfo.io/country || true)
if test "$country" != GB; then
    country=$(docker exec "$cid" curl -4fsS --max-time 12 https://www.cloudflare.com/cdn-cgi/trace | sed -n 's/^loc=//p')
fi
test "$country" = GB
touch "$gate/ready"
docker wait "$cid"
exit 1
