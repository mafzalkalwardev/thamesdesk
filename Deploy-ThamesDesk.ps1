param([string]$ConfigPath = "$HOME\Downloads\uk-lon (1).conf", [switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
$server = 'ubuntu@89.168.127.135'
$key = "$HOME\.ssh\oracle_indus"
$options = @('-i',$key,'-o','BatchMode=yes','-o','StrictHostKeyChecking=yes','-o','ConnectTimeout=12')
$files = @('Dockerfile','chromium-seccomp.json','desktop.sh','install.sh','start.sh','thamesdesk.service','thamesdesk.nginx','validate.py','test_validate.py')
foreach ($file in $files) {
    $path = Join-Path $PSScriptRoot $file
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "Missing $file" }
    if ([IO.File]::ReadAllText($path).Contains("`r")) { throw "Expected LF endings in $file" }
}
if (!(Test-Path -LiteralPath $key -PathType Leaf)) { throw 'SSH identity missing' }
if (![IO.File]::ReadAllText($ConfigPath).Contains('uk-lon.prod.surfshark.com:51820')) { throw 'Check London configuration' }
if ($CheckOnly) { Write-Output 'Local preflight passed'; return }
$stage = & ssh.exe @options $server 'sudo -n true && umask 077 && mktemp -d /tmp/thamesdesk.XXXXXXXXXX'
if ($LASTEXITCODE -ne 0 -or $stage -is [array] -or $stage -cnotmatch '^/tmp/thamesdesk\.[a-zA-Z0-9]{10}$') { throw 'Cannot create private staging folder. Check SSH and sudo.' }
Push-Location -LiteralPath $PSScriptRoot
try {
    & scp.exe @options @files "${server}:$stage/"
    if ($LASTEXITCODE -ne 0) { throw 'Project upload failed' }
    & scp.exe @options $ConfigPath "${server}:$stage/wg.conf"
    if ($LASTEXITCODE -ne 0) { throw 'Configuration upload failed' }
    & ssh.exe @options $server "cd $stage && chmod 600 wg.conf && sudo -n bash install.sh"
    if ($LASTEXITCODE -ne 0) { throw 'Deployment incomplete. Share only the error, never credentials.' }
} finally {
    Pop-Location
    & ssh.exe @options $server "sudo -n rm -rf -- $stage"
}
