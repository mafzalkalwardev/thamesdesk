FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends chromium chromium-sandbox xvfb openbox x11vnc novnc websockify socat curl ca-certificates fonts-liberation dbus-x11 util-linux procps && rm -rf /var/lib/apt/lists/* && useradd -m desk
COPY desktop.sh /desktop.sh
ENV DISPLAY=:88
CMD ["bash","/desktop.sh"]
