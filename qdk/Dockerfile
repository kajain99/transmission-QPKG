# QNAP QDK (qbuild) in a container, so the QPKG can be built on macOS/Windows/any Linux.
FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bsdextrautils \
        ca-certificates \
        gcc \
        git \
        libc6-dev \
        make \
        openssl \
        python3 \
        rsync \
    && rm -rf /var/lib/apt/lists/*

# Pinned QDK commit; mirrors InstallToUbuntu.sh without its outdated apt dependencies
ARG QDK_REF=b4defae2a49fb61a1d2eb8705114e65694281ef5
RUN git clone https://github.com/qnap-dev/QDK /tmp/QDK \
    && cd /tmp/QDK \
    && git checkout "$QDK_REF" \
    && make -C src \
    && cp src/bin/qpkg_encrypt /bin/ \
    && cp -r shared /usr/share/QDK \
    && mkdir -p /etc/config \
    && sed -e '2d' shared/qdk.conf > /etc/config/qdk.conf \
    && sed -i '2iQDK_PATH_P=/usr/share' /etc/config/qdk.conf \
    && rm -rf /tmp/QDK

ENV PATH="/usr/share/QDK/bin:${PATH}"
WORKDIR /src
ENTRYPOINT ["qbuild"]
