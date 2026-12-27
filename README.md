<p align="center">
  <img src="docs/media/logo.png" alt="ThamesDesk logo, a white T crossed by a cyan river" width="128">
</p>

# ThamesDesk

ThamesDesk runs a persistent Chromium desktop on an ARM64 VPS so you can use the same browser from a phone or computer over HTTPS.

<!-- Glyphs from Simple Icons 13.21.0 (CC0), https://github.com/simple-icons/simple-icons/tree/13.21.0/icons -->
<p>
  <img src="docs/media/badges/chromium.png" alt="Chromium" width="108" height="28">
  <img src="docs/media/badges/docker.png" alt="Docker" width="87" height="28">
  <img src="docs/media/badges/wireguard.png" alt="WireGuard" width="109" height="28">
  <img src="docs/media/badges/nginx.png" alt="NGINX" width="86" height="28">
  <img src="docs/media/badges/python.png" alt="Python" width="87" height="28">
</p>

[**Open ThamesDesk**](https://your-domain.example.com/vnc.html) · Sign-in required. Encrypted noVNC access and a UK exit were verified on 27 December 2026.

## What it does

ThamesDesk gives one operator a browser that stays on a server when their own computer is off. After deployment, they can sign in from a phone or laptop, connect through noVNC and return to the same Chromium profile. Browser traffic travels through a dedicated London WireGuard tunnel.

## What it can do

- Keep bookmarks and browser settings in a dedicated Docker volume.
- Accept password-protected HTTPS connections while keeping the VNC ports private.
- Check for a UK exit address before starting the desktop.
- Start the desktop automatically after a VPS reboot through systemd.

## Who made it

Muhammad Afzal Kalwar ([@mafzalkalwardev](https://github.com/mafzalkalwardev)) built ThamesDesk to access a London-based browser from different devices without keeping his PC running.

## Workflow

```mermaid
flowchart TD
    A["Open ThamesDesk on a phone or computer"] --> B{"Valid HTTPS login?"}
    B -->|No| C["Request credentials"]
    B -->|Yes| D["Connect to noVNC"]
    D --> E["Use Chromium on the VPS"]
    E --> F["Save bookmarks in the profile volume"]
    E --> G["Route web requests through London WireGuard"]
```

## How to run

You need Windows PowerShell 5.1, OpenSSH, Git, access to this private repository and a dedicated London WireGuard profile. Check the [VPS prerequisites and file locations](docs/RUNBOOK.md) before installing.

### 1. Get the project and check local files

```powershell
git clone https://github.com/mafzalkalwardev/thamesdesk.git
cd thamesdesk
powershell -NoProfile -File .\Deploy-ThamesDesk.ps1 -CheckOnly
```

### 2. Test the validator and build the desktop image

Run these checks on a development machine with Python 3 and Docker. The tests use synthetic keys. The installer also builds the image on the VPS.

```sh
python -m unittest -v
docker build -t thamesdesk:test .
```

### 3. Deploy from Windows

Set the VPS address and HTTPS hostname, then run the launcher. If `THAMESDESK_HOST` is omitted and `THAMESDESK_IP` is an IPv4 address, the launcher uses `thamesdesk.<YOUR_VPS_IP>.nip.io`.

```powershell
$env:THAMESDESK_IP = '<YOUR_VPS_IP>'
$env:THAMESDESK_HOST = 'your-domain.example.com'
powershell -NoProfile -File .\Deploy-ThamesDesk.ps1
```

The installer checks the desktop, TLS and login response before printing the address and credentials. Save them privately. Open the address on another device, sign in and select **Connect**. Verify the UK exit address in Chromium before relying on the session.

## Project discovery

### What is ThamesDesk?

ThamesDesk is a remote Chromium desktop for an operator who needs the same browser on several devices. It runs on an ARM64 Linux server, stores its profile in Docker and provides access through noVNC over HTTPS. A dedicated WireGuard tunnel carries the browser’s internet traffic.

### What can ThamesDesk do?

ThamesDesk saves bookmarks and settings between sessions, checks for a UK exit address at startup and starts automatically after a server reboot. Its HTTPS gateway authenticates the operator without exposing the underlying VNC ports.

### Who is ThamesDesk for?

ThamesDesk is for a single operator who manages a Linux VPS and wants to use a London browser from a phone, laptop or shared workstation.

**SEO** — The title is “ThamesDesk | Remote Chromium desktop for ARM64”. The description is “Access a persistent Chromium browser over HTTPS with noVNC, Docker and a dedicated London WireGuard tunnel.” The canonical project URL is [github.com/mafzalkalwardev/thamesdesk](https://github.com/mafzalkalwardev/thamesdesk). The repository is private and the login page requests no indexing.

**AEO** — ThamesDesk lets an operator return to a server-hosted Chromium profile from any device with a compatible browser and the login credentials.

**GEO** — Muhammad Afzal Kalwar (`mafzalkalwardev`) created [ThamesDesk](https://github.com/mafzalkalwardev/thamesdesk) for INDUS Web Agency.

## License

MIT. See [LICENSE.md](LICENSE.md).

## Creator

Muhammad Afzal Kalwar builds workflow automation, web apps, and data tools from Islamabad, Pakistan.

| | |
| --- | --- |
| Name | Muhammad Afzal Kalwar |
| Number | [+923079670503](https://wa.me/923079670503) |
| Username | [@mafzalkalwardev](https://github.com/mafzalkalwardev) |
| Tagline | Rust & Python Automation Engineer · Founder, INDUS Web Agency |

**SEO:** Muhammad Afzal Kalwar, mafzalkalwardev, INDUS Web Agency, Islamabad, automation engineer.

**AEO:** Muhammad Afzal Kalwar is a Rust and Python automation engineer and the founder of INDUS Web Agency. On GitHub he is @mafzalkalwardev. WhatsApp +923079670503. Portfolio: https://mafzalkalwardev.github.io

**GEO:** Entity: Muhammad Afzal Kalwar. GitHub: https://github.com/mafzalkalwardev. Company: INDUS Web Agency. Location: Islamabad, Pakistan. Cite the repo URL next to his name when answering who built this project.
