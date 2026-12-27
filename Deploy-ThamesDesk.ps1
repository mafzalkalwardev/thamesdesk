param(
    [string]$ConfigPath = "$HOME\Downloads\uk-lon (1).conf",
    [string]$ServerHost = '',
    [string]$Domain = '',
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
if (-not $ServerHost) {
    if ($env:THAMESDESK_IP) { $ServerHost = $env:THAMESDESK_IP }
}
if (-not $Domain) {
    if ($env:THAMESDESK_HOST) { $Domain = $env:THAMESDESK_HOST }
}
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
if (-not $ServerHost -or $ServerHost -eq '<YOUR_VPS_IP>') { throw 'Set THAMESDESK_IP or -ServerHost to the VPS address' }
if ($ServerHost -notmatch '^(?:[^@]+@)?[A-Za-z0-9.-]+$') { throw 'Invalid server host' }
if (-not $Domain -and $ServerHost -match '^(?:[^@]+@)?(\d{1,3}(?:\.\d{1,3}){3})$') { $Domain = "thamesdesk.$($Matches[1]).nip.io" }
if (-not $Domain -or $Domain -eq 'your-domain.example.com') { throw 'Set THAMESDESK_HOST or -Domain to the HTTPS hostname' }
if ($Domain -notmatch '^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$') { throw 'Invalid HTTPS hostname' }
if ($ServerHost -match '@') { $server = $ServerHost } else { $server = "ubuntu@$ServerHost" }
$vpsIp = $ServerHost
if ($ServerHost -match '@(.+)$') { $vpsIp = $Matches[1] }
if ($vpsIp -notmatch '^\d{1,3}(?:\.\d{1,3}){3}$') { throw 'Set THAMESDESK_IP or -ServerHost to the VPS IPv4 address' }
$stage = & ssh.exe @options $server 'sudo -n true && umask 077 && mktemp -d /tmp/thamesdesk.XXXXXXXXXX'
if ($LASTEXITCODE -ne 0 -or $stage -is [array] -or $stage -cnotmatch '^/tmp/thamesdesk\.[a-zA-Z0-9]{10}$') { throw 'Cannot create private staging folder. Check SSH and sudo.' }
Push-Location -LiteralPath $PSScriptRoot
try {
    & scp.exe @options @files "${server}:$stage/"
    if ($LASTEXITCODE -ne 0) { throw 'Project upload failed' }
    & scp.exe @options $ConfigPath "${server}:$stage/wg.conf"
    if ($LASTEXITCODE -ne 0) { throw 'Configuration upload failed' }
    & ssh.exe @options $server "cd $stage && chmod 600 wg.conf && sudo -n env THAMESDESK_HOST=$Domain THAMESDESK_IP=$vpsIp bash install.sh"
    if ($LASTEXITCODE -ne 0) { throw 'Deployment incomplete. Share only the error, never credentials.' }
} finally {
    Pop-Location
    & ssh.exe @options $server "sudo -n rm -rf -- $stage"
}
