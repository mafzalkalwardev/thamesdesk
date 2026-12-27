# Operator runbook

Requires Linux, existing Docker, systemd, WireGuard tools, iproute2, Python 3, openssl, htpasswd, curl, nginx with www-data workers, and a valid TLS certificate for indus-london.89.168.127.135.nip.io. Check available RAM, disk, DNS and existing nginx names before installing. Do not replace existing sites.

Place a dedicated Surfshark London config in /etc/indus-london/wg.conf owned by root with mode 600. Run python3 validate.py /etc/indus-london/wg.conf. From a clean checkout run sudo bash install.sh. Read the login from /etc/indus-london/login.password as root. Open /vnc.html on the HTTPS hostname and connect. The front door uses Basic authentication and the internal VNC socket has no separate password.

Verify unauthenticated access gives 401, authenticated WebSocket connects, Chromium shows a UK IP and stored bookmarks persist after restarting only indus-london.service. Confirm the host route and other sites are unchanged. To take offline, stop and disable indus-london.service and unlink only its nginx site, validate nginx and reload. Preserve the profile and key.
