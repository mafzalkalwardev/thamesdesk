# ThamesDesk

ThamesDesk gives one operator a persistent Chromium desktop with a dedicated London WireGuard route on an ARM64 VPS.

## What it does

Deploy once from Windows PowerShell. Open the password-protected noVNC session over HTTPS from your phone or another computer, even when the original PC is off. Chromium runs inside a container with its own profile and a single WireGuard route. The desktop waits for a British exit address before accepting connections.

## What it can do

- Reuse the same bookmarks between launches.
- Serve the desktop through a dedicated HTTPS hostname while keeping VNC private.
- Keep browser traffic off the host's default internet route.

## Who made it

Muhammad Afzal Kalwar built ThamesDesk for INDUS Web Agency.

## How to run

Use Windows PowerShell 5.1 with OpenSSH and a current checkout. Run `powershell -NoProfile -File .\Deploy-ThamesDesk.ps1`. Read [the runbook](docs/RUNBOOK.md) for setup and remote access. Live verification is tracked in [issue 1](../../issues/1).

## Workflow

```mermaid
flowchart TD
  PC[Phone or browser] --> SSH[HTTPS gateway]
  SSH --> Auth[Password check]
  Auth --> VNC[noVNC desktop]
  VNC --> Browser[Chromium]
  Browser --> VPN[London WireGuard]
```

## Project discovery

**Who can connect?** Viewers need the HTTPS URL and login. Only deployment requires SSH.

**Where does the profile live?** In a dedicated Docker volume on the VPS.

**What happens if the tunnel drops?** The browser loses its network route. The PC can disconnect after installation.

ThamesDesk is a private ARM64 remote browser project using Docker, noVNC and WireGuard. There is no public landing page.

[ Muhammad Afzal Kalwar ](https://github.com/mafzalkalwardev) · INDUS Web Agency
