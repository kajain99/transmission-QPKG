#!/usr/bin/env bash
# Builds the Transmission Docker image and the QPKG that installs it.
#
#   ./build.sh image <dockerhub-user>/transmission   build the multi-arch image and push it
#   ./build.sh qpkg  <dockerhub-user>/transmission   build build/transmission_<version>.qpkg
#   ./build.sh all   <dockerhub-user>/transmission   both
#
# Environment overrides:
#   ALPINE_VERSION   Alpine release to take Transmission from (default 3.25)
#   PLATFORMS        image platforms (default linux/arm/v7,linux/arm64,linux/amd64)
#   PKG_VERSION      exact transmission-daemon package version, e.g. 4.1.4-r0 (default: latest in ALPINE_VERSION)
set -euo pipefail
cd "$(dirname "$0")"

ALPINE_VERSION="${ALPINE_VERSION:-3.25}"
PLATFORMS="${PLATFORMS:-linux/arm/v7,linux/arm64,linux/amd64}"
BUILDER="qpkg-multiarch"
QDK_IMAGE="qdk-builder:local"

usage() {
    sed -n '2,12s/^# \{0,1\}//p' "$0"
    exit 1
}

[ $# -eq 2 ] || usage
CMD="$1"
IMAGE="$2"
[[ "$IMAGE" == */* ]] || { echo "Image must look like <dockerhub-user>/transmission" >&2; exit 1; }

if [ -z "${PKG_VERSION:-}" ]; then
    PKG_VERSION="$(curl -fsSL "https://dl-cdn.alpinelinux.org/alpine/v${ALPINE_VERSION}/community/armv7/APKINDEX.tar.gz" \
        | tar -xzO APKINDEX \
        | awk '/^P:/ { pkg = substr($0, 3) } /^V:/ && pkg == "transmission-daemon" { print substr($0, 3) }')"
fi
[ -n "$PKG_VERSION" ] || { echo "Could not find transmission-daemon in Alpine ${ALPINE_VERSION}" >&2; exit 1; }
VERSION="${PKG_VERSION%-r*}"
echo "Transmission ${VERSION} (Alpine ${ALPINE_VERSION}, package ${PKG_VERSION})"

build_image() {
    # A docker-container builder can build and push multi-platform images with any image store
    docker buildx inspect "$BUILDER" >/dev/null 2>&1 \
        || docker buildx create --name "$BUILDER" --driver docker-container >/dev/null

    # No provenance/SBOM: their "unknown/unknown" manifest entries confuse older Docker on QNAP
    docker buildx build \
        --builder "$BUILDER" \
        --platform "$PLATFORMS" \
        --build-arg "ALPINE_VERSION=${ALPINE_VERSION}" \
        --build-arg "TRANSMISSION_PKG=${PKG_VERSION}" \
        --provenance=false \
        --sbom=false \
        --tag "${IMAGE}:${VERSION}" \
        --tag "${IMAGE}:latest" \
        --push \
        docker
    echo "Pushed ${IMAGE}:${VERSION} and ${IMAGE}:latest"
}

build_qpkg() {
    if ! docker buildx imagetools inspect "${IMAGE}:${VERSION}" >/dev/null 2>&1; then
        echo "Warning: ${IMAGE}:${VERSION} is not in the registry yet — the QPKG install will fail until it is pushed" >&2
    fi

    docker build --quiet --tag "$QDK_IMAGE" qdk >/dev/null

    local stage="build/qdk-project"
    rm -rf "$stage"
    mkdir -p "$stage/shared"
    cp -R qpkg/. "$stage/"
    # QDK refuses to build a package without data; the app itself lives in the Docker image
    touch "$stage/shared/nothing"
    sed "s|^DOCKER_IMAGE=.*|DOCKER_IMAGE=\"\${DOCKER_IMAGE:-${IMAGE}:${VERSION}}\"|" package_routines > "$stage/package_routines"
    sed -i.bak "s|^QPKG_VER=.*|QPKG_VER=\"${VERSION}\"|" "$stage/qpkg.cfg" && rm "$stage/qpkg.cfg.bak"

    docker run --rm --volume "$PWD/$stage:/src" "$QDK_IMAGE"

    cp "$stage"/build/*.qpkg build/
    rm -rf "$stage"
    echo "Built: $(ls build/*_"${VERSION}".qpkg)"
}

case "$CMD" in
    image) build_image ;;
    qpkg) build_qpkg ;;
    all) build_image && build_qpkg ;;
    *) usage ;;
esac
