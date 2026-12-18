# NeroNet for Docker (x86-64 or ARM64): QQ and the package must match the target architecture.
#
# Build context (see README.md):
#   NeroNet/   the extracted NeroNet-<version>-linux-<arch>-with-node package
#   qq.deb     the official Linux QQ package for the same architecture (not distributed with NeroNet)
#   neronet-entrypoint.sh
# BASE_IMAGE: the same Ubuntu 24.04 from another registry, where Docker Hub cannot be reached.
ARG BASE_IMAGE=ubuntu:24.04
FROM ${BASE_IMAGE}

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=zh_CN.UTF-8 \
    LC_ALL=zh_CN.UTF-8

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates tzdata locales xvfb x11vnc dbus-x11 fonts-noto-cjk ffmpeg procps \
      xdotool imagemagick zbar-tools qrencode \
      libgbm1 libnss3 libxss1 libasound2t64 libgtk-3-0t64 libnotify4 libsecret-1-0 libatk-bridge2.0-0t64 xdg-utils \
 && sed -i 's/^# *zh_CN.UTF-8/zh_CN.UTF-8/' /etc/locale.gen && locale-gen \
 && rm -rf /var/lib/apt/lists/*

COPY qq.deb /tmp/qq.deb
RUN deb="$(dpkg-deb -f /tmp/qq.deb Architecture)" host="$(dpkg --print-architecture)" \
 && { [ "$deb" = "$host" ] || { echo "qq.deb 是 $deb 架构的安装包，这台机器是 $host：请换成 $host 的 Linux QQ 安装包" >&2; exit 1; }; } \
 && apt-get update \
 && apt-get install -y --no-install-recommends /tmp/qq.deb \
 && rm -f /tmp/qq.deb && rm -rf /var/lib/apt/lists/*

# The bot runs as an ordinary user, "neronet" (uid 1000), or as the one docker run --user names (the
# installer does so for PUID/PGID); QQ's login data, NeroNet's data and the binding cache live on the
# /data volume. TZ: the run's, else Asia/Shanghai (entry point).
RUN (userdel --remove ubuntu 2>/dev/null || true) \
 && useradd --create-home --uid 1000 neronet \
 && mkdir -p /data /opt/neronet && chown neronet:neronet /data
COPY --chown=root:root NeroNet /opt/neronet/NeroNet
COPY neronet-entrypoint.sh /usr/local/bin/neronet-entrypoint
COPY neronet-login-qr.sh /usr/local/bin/neronet-login-qr
RUN chmod 755 /usr/local/bin/neronet-entrypoint /usr/local/bin/neronet-login-qr \
 && /opt/neronet/NeroNet/scripts/test-neronet.sh > /dev/null

USER neronet
ENV HOME=/data/home DISPLAY=:99
VOLUME ["/data"]
EXPOSE 5099 3000 3001 5900
STOPSIGNAL SIGTERM
# Healthy: attached to the logged-in bot QQ (the readiness address answers 200). While NeroNet waits
# for the QQ login or for the bot account, the container is reported unhealthy after the start period,
# so that `docker ps` shows that someone has to log in.
HEALTHCHECK --interval=30s --timeout=5s --start-period=5m --retries=3 \
  CMD ["/opt/neronet/NeroNet/node", "-e", "fetch('http://127.0.0.1:5100/').then(r=>process.exit(r.status===200?0:1),()=>process.exit(1))"]
ENTRYPOINT ["/usr/local/bin/neronet-entrypoint"]
