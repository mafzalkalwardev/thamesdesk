#!/bin/bash
set -eu
until test -f /run/gate/ready; do sleep 1; done
socat UNIX-LISTEN:/run/gate/browser.sock,mode=660,group=www-data,fork TCP:127.0.0.1:6080 &
exec runuser -u desk -- bash -ec '
export HOME=/home/desk
cd /home/desk
Xvfb :88 -screen 0 1440x900x24 -nolisten tcp &
until test -S /tmp/.X11-unix/X88; do sleep .2; done
openbox &
x11vnc -display :88 -localhost -forever -shared -nopw -rfbport 5900 &
websockify --web=/usr/share/novnc 127.0.0.1:6080 127.0.0.1:5900 &
chromium --no-first-run --disable-dev-shm-usage --user-data-dir=/home/desk/profile about:blank &
wait -n
exit 1'
