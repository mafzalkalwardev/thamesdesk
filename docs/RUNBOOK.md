# Launch ThamesDesk

Use a trusted Windows checkout. You need PowerShell 5.1, ssh, scp, a verified host key, the existing oracle_indus identity and a dedicated London WireGuard profile under Downloads named `uk-lon (1).conf`. Supply -ConfigPath to change the file. The VPS needs passwordless sudo, systemd, Docker, nginx, curl, openssl, Python 3, WireGuard tools, nsenter and iproute2. Check free memory and storage before the first build.

Run Open-ThamesDesk.ps1 from PowerShell. On first use it uploads only the listed runtime files and config in a private temporary directory. It builds the image, generates credentials and starts two dedicated units. Later launches reconnect without replacing the profile or credentials. Keep the terminal open. Browse to http://127.0.0.1:16083/vnc.html and sign in as london with the printed password. Click Connect. The loopback connection travels over SSH to the VPS. Never forward this port publicly.

If startup fails, check sudo journalctl -u thamesdesk -u thamesdesk-gateway --no-pager -n 50. Check the current GB address inside Chromium and confirm bookmarks persist after restarting only thamesdesk. To stop both units use sudo systemctl disable --now thamesdesk-gateway thamesdesk. Keep /etc/thamesdesk and the thamesdesk-profile volume private. No keys are needed for python3 -m unittest -v.
