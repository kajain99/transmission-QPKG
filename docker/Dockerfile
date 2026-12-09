# Transmission daemon with web UI on Alpine.
# Unlike linuxserver/transmission, this image is also built for linux/arm/v7 (32-bit ARM QNAPs).
ARG ALPINE_VERSION=3.25
FROM alpine:${ALPINE_VERSION}

# Exact package version, e.g. 4.1.4-r0 — build.sh resolves it from the Alpine index
ARG TRANSMISSION_PKG
RUN apk add --no-cache \
        "transmission-daemon${TRANSMISSION_PKG:+=$TRANSMISSION_PKG}" \
        transmission-remote \
        jq \
        su-exec \
        tini \
        tzdata \
    && transmission-daemon --version

COPY --chmod=755 entrypoint.sh /entrypoint.sh

ENV PUID=0 \
    PGID=0 \
    TZ=Etc/UTC

EXPOSE 9091 51413/tcp 51413/udp
VOLUME ["/config", "/downloads"]

ENTRYPOINT ["/sbin/tini", "--", "/entrypoint.sh"]
