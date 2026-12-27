$ErrorActionPreference = 'Stop'
$file = Join-Path $PSScriptRoot 'start.sh'
$key = "$HOME\.ssh\oracle_indus"
$server = 'ubuntu@89.168.127.135'
$opts = @('-i',$key,'-o','StrictHostKeyChecking=yes','-o','BatchMode=yes')
$hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash.ToLowerInvariant()
$policy = Join-Path $PSScriptRoot 'chromium-seccomp.json'
$policyHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $policy).Hash.ToLowerInvariant()
$dir = & ssh.exe @opts $server 'umask 077 && mktemp -d /tmp/td-fix.XXXXXXXXXX'
if ($LASTEXITCODE -ne 0 -or $dir -is [array] -or $dir -cnotmatch '^/tmp/td-fix\.[a-zA-Z0-9]{10}$') { throw 'SSH staging failed' }
try {
    & scp.exe @opts $file $policy "${server}:$dir/"
    if ($LASTEXITCODE -ne 0) { throw 'Upload failed' }
    $remote = @'
set -eu
cd STAGEDIR
echo 'CHECKSUM  start.sh' | sha256sum -c -
echo 'POLICYHASH  chromium-seccomp.json' | sha256sum -c -
bash -n start.sh
test -f /etc/thamesdesk/managed
test -f /opt/thamesdesk/start.sh
if docker ps --filter volume=thamesdesk-profile --format '{{.Names}}' | grep -vx thamesdesk; then echo 'Shared profile detected, stopping repair'; exit 1; fi
bash ./start.sh --probe
since=$(date --iso-8601=seconds)
cp -p /opt/thamesdesk/start.sh /opt/thamesdesk/start.sh.before-$(date +%s)
install -m 644 chromium-seccomp.json start.sh /opt/thamesdesk/
systemctl restart thamesdesk
for n in $(seq 1 90); do
    if curl -fsS --max-time 2 --unix-socket /run/thamesdesk/browser.sock http://localhost/vnc.html >/dev/null 2>&1; then
        sleep 8
        if docker exec thamesdesk pgrep -f '^[^ ]*chromium .*--type=renderer' >/dev/null 2>&1 && docker exec -u desk thamesdesk readlink /home/desk/profile/SingletonLock | grep -Eq '^thamesdesk-[0-9]+$'; then
            test "$(docker exec thamesdesk curl -4fsS --max-time 12 https://www.cloudflare.com/cdn-cgi/trace | sed -n 's/^loc=//p')" = GB || { echo 'UK exit recheck inconclusive'; exit 1; }
            echo 'Chromium renderer and UK exit verified. Reconnect at https://thamesdesk.89.168.127.135.nip.io/vnc.html'
            exit 0
        fi
    fi
    sleep 1
done
journalctl -u thamesdesk --since "$since" -n 30 --no-pager | grep -Ei 'sandbox|singleton|namespace|fatal:|profile appears|failed|error' || true
exit 1
'@
    $remote = $remote.Replace('STAGEDIR',$dir).Replace('CHECKSUM',$hash).Replace('POLICYHASH',$policyHash).Replace("`r","")
    $tmp = [IO.Path]::GetTempFileName()
    try {
        [IO.File]::WriteAllText($tmp,$remote + "`n",[Text.UTF8Encoding]::new($false))
        & scp.exe @opts $tmp "${server}:$dir/repair.sh"
        if ($LASTEXITCODE -ne 0) { throw 'Repair upload failed' }
    } finally { Remove-Item -LiteralPath $tmp }
    & ssh.exe @opts $server "bash -n $dir/repair.sh && sudo -n bash $dir/repair.sh"
    if ($LASTEXITCODE -ne 0) { throw 'Repair not verified. Check the error above.' }
} finally {
    & ssh.exe @opts $server "rm -f $dir/chromium-seccomp.json $dir/start.sh $dir/repair.sh && rmdir $dir"
}
