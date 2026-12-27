# Launch ThamesDesk

Use a trusted Windows checkout. You need PowerShell 5.1, ssh, scp, a verified host key, the existing oracle_indus identity and a dedicated London WireGuard profile under Downloads named `uk-lon (1).conf`. Supply -ConfigPath to change the file. The VPS needs passwordless sudo, systemd, Docker, nginx, curl, openssl, Python 3, WireGuard tools, nsenter and iproute2. Check free memory and storage before the first build.

The initial HTTPS setup also requires Certbot with an existing ACME account, a working renewal timer and inbound HTTP/HTTPS. This deployment uses a dedicated hostname such as `your-domain.example.com` or `thamesdesk.<YOUR_VPS_IP>.nip.io`. Check DNS and available capacity first.

Set `THAMESDESK_IP` to `<YOUR_VPS_IP>` and `THAMESDESK_HOST` to the HTTPS hostname before deploying. You can also pass `-ServerHost` and `-Domain` to Deploy-ThamesDesk.ps1. Repair-ThamesDesk.ps1 uses the same `THAMESDESK_IP` or `-ServerHost` value. The installer reads those variables on the VPS, confirms the hostname resolves to that address, and writes the nginx site from the `your-domain.example.com` template.

Run Deploy-ThamesDesk.ps1 once from the trusted checkout. Use -CheckOnly for local checks. A successful install prints the HTTPS link and login in your local terminal. Save the password privately. Open /vnc.html on another network and click Connect. The PC can be turned off afterward. Ports 5900 and 6080 remain inside the container. The installer creates a new site and gracefully reloads nginx after syntax validation.

Verify Chromium shows a GB exit. Check bookmarks after restarting only thamesdesk.service. Confirm the host route and other sites remain unchanged. If needed, reconnect over SSH and check sudo journalctl -u thamesdesk -n 50 and sudo nginx -t. Rerun with the same config after fixing prerequisites. Never share credentials in logs. To take offline, stop and disable thamesdesk.service, remove only its site from sites-enabled, then test and reload nginx. Preserve the private profile and key.

Run python3 -m unittest -v and bash -n on each shell file before deployment.
