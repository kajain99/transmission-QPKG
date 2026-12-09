# Transmission QPKG for QNAP

## What It Is

This is a QPKG package designed to simplify the installation of **Transmission** on QNAP NAS devices. Transmission is a lightweight, open-source BitTorrent client known for its speed and ease of use. This QPKG leverages QNAP's **Container Station** and the official Transmission Docker image linuxserver/transmission:4.0.6 for seamless deployment. It is built using QNAP's **QDK Kit**, ensuring compatibility with QNAP systems.

---

## What It Needs

To use this QPKG, you will need:

- A QNAP NAS with **Container Station** installed and configured.
- App Store settings adjusted to allow unsigned applications. This QPKG is unsigned, as it was created independently. To ensure safety, download the QPKG from a trusted source, and you can always review the source code provided on GitHub for transparency.

---

## How to Install

### Step 1: Enable Unsigned Package Installation

Since this QPKG is unsigned, you'll need to allow the installation of unsigned applications:

1. Open your QNAP **App Center**.
2. Navigate to **Settings** > **General**.
3. Enable the option **Allow installation of applications without valid signatures**.

### Step 2: Install the QPKG

1. Download the Transmission QPKG from this repository: [Transmission QPKG 4.0.6](https://github.com/kajain99/transmission-QPKG/blob/main/transmission_4.0.6.qpkg)
2. Open the App Center on your QNAP device and click **Install Manually**.
3. Select the downloaded QPKG file and follow the on-screen instructions to complete the installation.

---

## Configuration and Initial Run

- On the first run, Transmission will be set up automatically. The default configuration files and settings will be stored in a designated folder within your QNAP shares.
- To access Transmission:
  1. Open a web browser and navigate to:  
     `http://<your-qnap-ip>:9091`  
     Replace `<your-qnap-ip>` with the IP address of your QNAP device (e.g., `192.168.1.100`).
  2. The default username is `qnap_transmission` and the password is `transmission_password`.
  3. We mount ALL your shared folders from QNAP to /mnt directory of transmission container. So its very easy to access the webinterface and specify your download directory. 


## Managing Downloads

Once Transmission is running, you can add torrents via:

1. **Web Interface**:
   - Upload `.torrent` files or paste magnet links directly into the web interface.
2. **Watch Folder**:
   - Place `.torrent` files into the designated "watch folder," and Transmission will start downloading them automatically.
   - The watch folder location can be configured in the settings.

---

## Building Your Own Image and QPKG (32-bit ARM support)

`linuxserver/transmission` no longer provides 32-bit ARM images, so on ARMv7 QNAPs (e.g. the TS-x31P series) the install fails with
`Failed to pull transmission Docker image` (`no matching manifest for linux/arm/v7`).
This repository can build its own Transmission image for `linux/arm/v7`, `linux/arm64` and `linux/amd64`, and a QPKG that uses it:

- `docker/`: Alpine + `transmission-daemon` with the web UI (Transmission 4.1.x). It accepts the same environment variables
  as `linuxserver/transmission` (`USER`, `PASS`, `PUID`, `PGID`, `TZ`) plus `DOWNLOAD_DIR` and `WATCH_DIR`.
- `qdk/`: QNAP's QDK in a container, so the QPKG can be built on any machine with Docker.
- `qpkg/`: QPKG configuration and icons.
- `build.sh`: builds and pushes the image, then builds the QPKG with that image.

You need Docker Desktop (or Docker with buildx) and a Docker Hub account with a **public** repository
(the NAS pulls the image without logging in):

```sh
docker login
./build.sh all <dockerhub-user>/transmission
```

This pushes `<user>/transmission:<version>` and `:latest`, then builds `build/transmission_<version>.qpkg`.
`./build.sh image …` and `./build.sh qpkg …` run the two steps separately. The Transmission version is the latest
`transmission-daemon` package in Alpine (`ALPINE_VERSION`, default `3.25`); see the top of `build.sh` for other options.

---

## Troubleshooting

- **The install log only says `Failed to …`**: the last lines of Docker's output are included in the error message
  in **Control Panel → System → System Logs**.
- **`bind: address already in use`**: another program uses port 51413 or 9091, typically Download Station or an older
  Transmission install. Find it over SSH with `netstat -tlnp | grep -E ':9091 |:51413 '`, stop it, then install the QPKG again.
- **Downloads folder**: when the `Download` shared folder exists, it is used as the default download directory (`/mnt/Download`)
  with images that support `DOWNLOAD_DIR`, such as the one built from `docker/`.

---

## Credits

- Built with QNAP's **QDK Kit**.
- Powered by the official Transmission Docker image: [linuxserver/transmission](https://hub.docker.com/r/linuxserver/transmission).

---

Enjoy seamless torrent downloading with Transmission on your QNAP NAS!
