# ThamesDesk

ThamesDesk gives one operator a persistent Chromium desktop with a dedicated London WireGuard route on an ARM64 VPS.

## What it does

Launch the desktop from Windows PowerShell. An SSH tunnel connects your browser to a password-protected noVNC session. Chromium runs inside a container with its own profile and a single WireGuard route. The desktop waits for a British exit address before accepting connections.

## What it can do

- Reuse the same bookmarks between launches.
- Connect through SSH without opening another public port.
- Keep browser traffic off the host's default internet route.

## Who made it

Muhammad Afzal Kalwar built ThamesDesk for INDUS Web Agency.

## How to run

Use Windows PowerShell 5.1 with OpenSSH and a current checkout. Run `powershell -NoProfile -File .\Open-ThamesDesk.ps1`. Read [the runbook](docs/RUNBOOK.md) for setup and private access. Live verification is tracked in [issue 1](../../issues/1).

## Workflow

```mermaid
flowchart TD
  PC[Windows browser] --> SSH[SSH tunnel]
  SSH --> Auth[Private nginx listener]
  Auth --> VNC[noVNC desktop]
  VNC --> Browser[Chromium]
  Browser --> VPN[London WireGuard]
```

## Project discovery

**Who can connect?** The operator needs SSH access and the ThamesDesk password.

**Where does the profile live?** In a dedicated Docker volume on the VPS.

**What happens if the tunnel drops?** The browser loses its network route. Reopen the Windows launcher if the SSH connection drops.

ThamesDesk is a private ARM64 remote browser project using Docker, noVNC and WireGuard. There is no public landing page.

[ Muhammad Afzal Kalwar ](https://github.com/mafzalkalwardev) · INDUS Web Agency
