#!/bin/bash
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
security=(--security-opt "seccomp=$PWD/chromium-seccomp.json" --security-opt no-new-privileges=true)
if [[ ${1:-} == --probe ]]; then
    echo "Testing sandboxed Chromium with an isolated profile..."
    if docker run --rm --network none --memory 1600m --pids-limit 512 --shm-size 256m \
        "${security[@]}" --user desk --entrypoint /usr/bin/timeout thamesdesk:local \
        -k 5 40 chromium --headless --disable-background-networking --no-first-run \
        --user-data-dir=/tmp/td-probe --dump-dom 'data:text/html,<p>td-render-ok</p>' \
        | grep -F 'td-render-ok' >/dev/null; then
        echo "Sandbox render passed"
        exit 0
    fi
    echo "Sandbox test failed. Inspect host restrictions below." >&2
    sysctl kernel.unprivileged_userns_clone kernel.apparmor_restrict_unprivileged_userns user.max_user_namespaces 2>/dev/null || true
    journalctl -k --since '2 minutes ago' --no-pager | grep -Ei 'apparmor=.*DENIED.*(chrom|userns)' | tail -5 || true
    exit 1
fi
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
    docker stop -t 20 "$name"
    if docker inspect "$name" >/dev/null 2>&1; then docker rm "$name"; fi
fi
owners=$(docker ps -q --filter volume=thamesdesk-profile)
if test -n "$owners"; then
    echo "Another container is using thamesdesk-profile. Refusing to share it." >&2
    exit 1
fi
cid=$(docker run -d "${security[@]}" --hostname thamesdesk --label app=thamesdesk --rm --name "$name" --network none --memory 1600m --cpus 1.5 --pids-limit 512 --shm-size=256m -v "$gate/resolv.conf:/etc/resolv.conf:ro" -v "$gate:/run/gate" -v thamesdesk-profile:/home/desk thamesdesk:local)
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
docker logs -f "$cid" 2>&1 | grep --line-buffered -Ei 'sandbox|singleton|namespace|fatal:|profile appears' >&2 &
# The desktop is still waiting for the ready file. Only recover locks
# belonging to this dedicated volume when no former owner is running.
test "$(docker ps -q --no-trunc --filter volume=thamesdesk-profile)" = "$cid"
lock=$(docker exec -u desk "$cid" readlink /home/desk/profile/SingletonLock || true)
if [[ -n "$lock" ]]; then
    [[ "$lock" =~ ^(thamesdesk|[a-f0-9]{12})-[0-9]+$ ]] || { echo "Unknown profile owner" >&2; exit 1; }
    previous=${lock%-*}
    if [[ "$previous" != thamesdesk ]]; then
        running=$(docker ps -q --filter "id=$previous")
        test -z "$running" || { echo "Previous owner is active" >&2; exit 1; }
    fi
    docker exec -u desk "$cid" bash -ec '
        cd /home/desk/profile
        test "$(readlink SingletonLock)" = "$1"
        if pgrep -x chromium >/dev/null; then exit 1; fi
        backup=$(mktemp -d ../saved-locks.XXXXXXXX)
        for f in SingletonCookie SingletonSocket SingletonLock; do
            if test -L "$f"; then mv -- "$f" "$backup/"; fi
        done
    ' bash "$lock"
fi
touch "$gate/ready"
docker wait "$cid"
exit 1
