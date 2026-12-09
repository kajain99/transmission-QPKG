# Transmission QPKG for QNAP

A QPKG that installs **Transmission** on QNAP NAS devices as a Docker container managed by **Container Station**.

> **Fork of [kajain99/transmission-QPKG](https://github.com/kajain99/transmission-QPKG).**
> The original package uses `linuxserver/transmission:4.0.6`, which no longer exists for 32-bit ARM.
> This fork ships its own Transmission image and works on ARMv7 QNAPs as well.

## What's changed in this fork

### Fixed

- **Install fails on 32-bit ARM QNAPs (ARMv7, e.g. the TS-x31P series)** with
  `Failed to pull transmission Docker image` / `no matching manifest for linux/arm/v7`.
  linuxserver.io dropped 32-bit ARM images in 2023; this fork uses its own image built for `linux/arm/v7`.
- **Downloads ended up inside the container** (in an anonymous Docker volume) unless you changed the folder by hand.
  The default download folder is now QNAP's `Download` share when it exists.
- **Errors were not logged.** When pulling the image or starting the container failed, the QNAP system log
  only said `Failed to …`. The last lines of Docker's output are now included in the log message.

### Added

- **Transmission 4.1.4** (was 4.0.6).
- **Support for ARMv7, ARM64 and x86-64 QNAPs** from one multi-arch image: [`pavelgil/transmission`](https://hub.docker.com/r/pavelgil/transmission).
- **Own Docker image** (`docker/`): Alpine + `transmission-daemon` with the web UI, configured by environment variables
  compatible with linuxserver's (`USER`, `PASS`, `PUID`, `PGID`, `TZ`) plus `DOWNLOAD_DIR` and `WATCH_DIR`.
- **One-command build** (`build.sh`) of both the image and the QPKG. The QPKG is built with QNAP's QDK inside
  a container (`qdk/`), so any machine with Docker can build it — no QNAP or Linux box needed.

---

## What It Needs

- A QNAP NAS with **Container Station** installed.
- App Center set to allow unsigned applications. This QPKG is unsigned because it was built independently;
  you can review all of its code in this repository.
- Free ports **9091** (web UI) and **51413** (BitTorrent). Download Station and other torrent clients often use 51413 —
  stop them first (see [Troubleshooting](#troubleshooting)).

---

## How to Install

### Step 1: Enable Unsigned Package Installation

1. Open your QNAP **App Center**.
2. Navigate to **Settings** > **General**.
3. Enable the option **Allow installation of applications without valid signatures**.

### Step 2: Install the QPKG

1. Download `transmission_<version>.qpkg` from the [Releases](../../releases) page, or build it yourself (see below).
2. Open the App Center on your QNAP device and click **Install Manually**.
3. Select the downloaded QPKG file and follow the on-screen instructions to complete the installation.

---

## Configuration and Initial Run

- On the first run, Transmission is set up automatically. Its configuration is stored in `.qpkg/transmission/config`
  on the volume the package is installed to.
- To access Transmission, open `http://<your-qnap-ip>:9091` in a browser.
- The default username is `qnap_transmission` and the password is `transmission_password`.
  They are set in `package_routines` and applied on every start, so change them there and rebuild the QPKG
  rather than in the web UI.
- All your shared folders with write access are mounted into the container under `/mnt/<share name>`,
  so you can pick any of them as a download directory in the web interface.
  Downloads go to `/mnt/Download` by default.

## Managing Downloads

- **Web interface**: upload `.torrent` files or paste magnet links.
- **Watch folder**: enable it in the web interface settings and point it at a folder under `/mnt/`.

---

## Building your own image and QPKG

You need Docker Desktop (or Docker with buildx) and a Docker Hub account with a **public** repository
(the NAS pulls the image without logging in).

```sh
docker login
./build.sh all <dockerhub-user>/transmission
```

This pushes `<user>/transmission:<version>` and `:latest` for `linux/arm/v7`, `linux/arm64` and `linux/amd64`,
then builds `build/transmission_<version>.qpkg` that uses that image.

- `./build.sh image …` and `./build.sh qpkg …` run the two steps separately.
- The Transmission version is the latest `transmission-daemon` package in Alpine (`ALPINE_VERSION`, default `3.25`).
  To update Transmission later, just run `./build.sh all …` again.
- See the top of `build.sh` for the other overrides (`PLATFORMS`, `PKG_VERSION`).

---

## Troubleshooting

Logs are in **Control Panel → System → System Logs** (or **QuLog Center**).

- **`bind: address already in use`** — another program uses port 51413 or 9091. Find it over SSH with
  `netstat -tlnp | grep -E ':9091 |:51413 '`. Typically it is Download Station or an older Transmission install;
  stop or uninstall it, then install the QPKG again.
- **`no matching manifest for linux/arm/v7`** — the package points to an image without 32-bit ARM support,
  e.g. the original `linuxserver/transmission`. Use the QPKG from this fork.
- **Checking the container manually** over SSH:
  ```sh
  DOCKER="$(getcfg container-station Install_Path -f /etc/config/qpkg.conf)/bin/docker"
  $DOCKER ps -a --filter name=transmission
  $DOCKER logs --tail 30 transmission
  ```

---

## Credits

- Original package by [kajain99](https://github.com/kajain99/transmission-QPKG) ([blog post](https://www.thestorageguy.net/easiest-install-of-transmission-on-qnap-with-a-qpkg-2/)).
- Built with QNAP's [QDK](https://github.com/qnap-dev/QDK).
- [Transmission](https://transmissionbt.com/) packaged by [Alpine Linux](https://pkgs.alpinelinux.org/packages?name=transmission-daemon).
