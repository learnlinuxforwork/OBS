# OBS

My OBS Studio setup for recording 1080p60 videos to upload to YouTube.
One command installs OBS and the Intel GPU drivers, then restores every setting.

## 📜 License and terms

> [!NOTE]
> **This repository is public.** Download it, or [fork it](https://github.com/learnlinuxforwork/OBS/fork) to make your own copy on GitHub.
> Questions: contact **Shea's Tech** at [school@sheastech.io](mailto:school@sheastech.io).
>
> - **License:** [GNU AGPL v3.0 or later](LICENSE). See also [learnlinuxforwork.com/license](https://learnlinuxforwork.com/license).
> - **Terms and conditions:** by using this project you agree to the [Learn Linux for Work terms](https://learnlinuxforwork.com/terms).
> - **Support:** [Support Learn Linux for Work](https://pay.sheastech.io/b/aEU039dindBv6UU14l). An open source project of Shea's Tech, LLC.
> - **Links:** [Learn Linux for Work Linktree](https://linktr.ee/learnlinuxforwork) · [Shea's Tech Linktree](https://linktr.ee/sheastech)

---

## ✅ Supported distributions

These scripts are built and tested for **these four systems only**. On anything else, they stop before installing anything.

| | Operating system | Intel/AMD (x86_64) | ARM (aarch64) | How OBS is installed |
|:-:|---|:-:|:-:|---|
| 🟠 | **Ubuntu 26.04 LTS** | ✅ | ✅ | OBS PPA on Intel/AMD, Ubuntu's own OBS on ARM |
| 🔴 | **Red Hat Enterprise Linux 10.2** (or newer 10.x) | ✅ | ❌ | Flatpak from Flathub |
| 🟢 | **Rocky Linux 10** | ✅ | ❌ | Flatpak from Flathub |
| 🔵 | **NixOS 26.05** (or newer) | ✅ | ✅ | NixOS module (`programs.obs-studio`) |

**How it's tested:** the Ubuntu setup is tested on the reference laptop. Every setup is also tested in clean Docker containers of each system, on both Intel/AMD and ARM: the full install, `check.sh`, the restored settings and `uninstall.sh` (NixOS: the module is evaluated and built with Nix). Containers have no webcam, mic or GPU, so those checks only run on real hardware.

> [!NOTE]
> **ARM computers** have no Intel QuickSync, so OBS records with x264 on the CPU (set up for you).
> **RHEL and Rocky on ARM aren't supported:** Flathub only builds OBS for x86_64, and EPEL and RPM Fusion don't package it. On ARM, use Ubuntu or NixOS.
> Ubuntu 24.04, RHEL 9, Rocky 9, NixOS 25.11, Fedora, Debian, Arch and other systems are **not supported**.
> RHEL must be registered with Red Hat (`sudo rhc connect`) so it can download packages.

---|---|---|
| 🟠 | **Ubuntu 26.04 LTS** | Official OBS PPA (`ppa:obsproject/obs-studio`) | ✅ Tested on the reference laptop |
| 🔴 | **Red Hat Enterprise Linux 10.2** (or newer 10.x) | Flatpak from Flathub | ✅ Supported · 🧪 real-hardware test pending |
| 🟢 | **Rocky Linux 10** | Flatpak from Flathub | ✅ Supported · 🧪 real-hardware test pending |
| 🔵 | **NixOS 26.05** (or newer) | NixOS module (`programs.obs-studio`) + `nixos-rebuild switch` | ✅ Supported · 🧪 real-hardware test pending |

> [!NOTE]
> Ubuntu 24.04, RHEL 9, Rocky 9, NixOS 25.11, Fedora, Debian, Arch and other systems are **not supported**.
> RHEL must be registered with Red Hat (`sudo rhc connect`) so it can download packages.

---

## 🚀 Quick start

**1. Get the repo.** Close OBS first if it's open.

```bash
git clone https://github.com/learnlinuxforwork/OBS.git ~/OBS
cd ~/OBS
```

No git? Download the [ZIP](https://github.com/learnlinuxforwork/OBS/archive/refs/heads/main.zip) instead. Or [fork it](https://github.com/learnlinuxforwork/OBS/fork) to make your own copy.

**2. Run the installer.** It finds your system and runs the right setup:

```bash
./setup/install.sh
```

**3. Check that everything is ready:**

```bash
./setup/check.sh
```

**4. Open OBS.** On RHEL or Rocky, start it from the app menu or with `flatpak run com.obsproject.Studio`.

**5. Finish two steps by hand.** Logins aren't stored in this repo, so you need to:
- connect YouTube under **Settings → Stream**
- choose your screen in the **Screen Capture** source when OBS asks

## ⚙️ Options and commands

| Command | What it does |
|---|---|
| `./setup/install.sh` | Install OBS, the Intel GPU drivers and every setting |
| `./setup/install.sh --cpu-encoder` | Record with x264 on the CPU (no Intel GPU, or QuickSync not found). Automatic on ARM |
| `./setup/install.sh --virtual-camera` | Also set up the **OBS Virtual Camera**, to use OBS as a webcam in Zoom, Teams or Meet |
| `./setup/check.sh` | Check the OS, OBS, GPU encoder, webcam, mic and settings. Changes nothing |
| `./setup/restore-config.sh <dir>` | Restore only the settings, without installing anything |
| `./setup/uninstall.sh` | Remove OBS. Your settings are kept |
| `./setup/uninstall.sh --purge` | Remove OBS and its settings (backed up to your home folder first) |

You can still run the script for your system directly: `setup/ubuntu-26.04.sh`, `setup/rhel-rocky-10.sh` or `setup/nixos-26.05.sh`.

## 🧰 What each script does

| Step | Ubuntu 26.04 | RHEL 10.2 / Rocky 10 | NixOS 26.05 |
|---|---|---|---|
| Installs OBS | `obs-studio` from the OBS PPA (ARM: from Ubuntu) | `com.obsproject.Studio` from Flathub | `programs.obs-studio` in [`nixos/obs.nix`](nixos/obs.nix) |
| Intel GPU encoding (x86_64) | `intel-media-va-driver-non-free`, `libmfx-gen1.2` | Flatpak `org.freedesktop.Platform.VAAPI.Intel` extension | `intel-media-driver`, `vpl-gpu-rt` |
| Webcam background removal | `obs-backgroundremoval` 2.1.0, unpacked into `~/.config/obs-studio/plugins` (checksum-verified; never through apt) | Flatpak `com.obsproject.Studio.Plugin.BackgroundRemoval` extension | `obs-studio-plugins.obs-backgroundremoval` |
| Tools for checking | `vainfo`, `v4l-utils` | `v4l-utils` (from CodeReady Builder) | `libva-utils`, `v4l-utils` |
| Virtual camera (`--virtual-camera`) | `v4l2loopback-dkms` | `akmod-v4l2loopback` (EPEL + RPM Fusion) | `programs.obs-studio.enableVirtualCamera` |
| Config location | `~/.config/obs-studio` | `~/.var/app/com.obsproject.Studio/config/obs-studio` | `~/.config/obs-studio` |
| Audio encoder | FDK AAC 320 kbps | FFmpeg AAC 320 kbps (Flatpak OBS has no FDK) | FDK AAC 320 kbps |
| Keeps existing logins | Yes | Yes | Yes |
| Backs up the old config first | Yes | Yes | Yes, plus `configuration.nix` |

On NixOS, change your choices later in `/etc/nixos/obs-settings.nix`, then run `sudo nixos-rebuild switch`.

> [!TIP]
> **Secure Boot and the virtual camera:** on Ubuntu, the virtual camera's kernel module must be signed. Ubuntu asks you to set a one-time password, then to confirm it in a blue *MOK management* screen on the next boot.

## 💾 The backup file

`backup/obs-config-backup-2026-12-20-nosecrets.tar.gz` is a full copy of the working config, with secrets removed.

It contains:
- the profile and recording settings
- the scene, mic filters and webcam source
- the webcam's Background Removal filter and the black panel behind it
- the UI layout and plugin settings

Removed for safety:
- the YouTube login
- the stream key
- the WebSocket password (OBS generates a new one)
- the screen-capture permission token

Your home folder is stored as `@HOME@` and filled in when the backup is restored, so it works for any username.

You can also restore it on its own, without installing anything:

```bash
./setup/restore-config.sh ~/.config/obs-studio
```

## 🖥️ Hardware this is tuned for

| Part | Details |
|---|---|
| Laptop | Clevo NS5x/NS7xPU chassis |
| CPU | 12th Gen Intel Core i5-1240P (Alder Lake, 16 threads) |
| GPU | Intel Iris Xe (Alder Lake-P GT2), integrated |
| RAM | 64 GB |
| Display | 1920×1080 @ 60 Hz |
| Webcam + mic | **NexiGo N960E FHD Webcam** (USB ID `3443:960e`), USB 2.0 |

The mic and webcam sources point at the NexiGo by its device name. With a different camera or mic, reselect them in the source properties.

## 🎬 Settings

| Area | Setting |
|---|---|
| Video | 1920×1080 base and output, 60 fps, NV12, Rec. 709 partial range |
| Recording | Hybrid MP4 (crash-safe), saved to `~/Videos` |
| Video encoder | Intel QuickSync H.264: CQP 20, TU4 (balanced), High profile, 2 s keyframes, 3 B-frames |
| Audio | 320 kbps AAC, 48 kHz stereo |
| Mic filters | RNNoise noise suppression → Gain +15.5 dB → Compressor (4:1, −18 dB) → Limiter (−1 dB) |
| Mic level | Mixer at 0 dB, about −17 LUFS with peaks around −3 dBFS |
| Webcam | V4L2 source, **MJPEG 1920×1080 @ 60 fps**, buffering off, 60-frame reset timeout |
| Webcam background | **Background Removal** filter (on by default) over a black panel the size of the webcam, so your background shows as solid black. Turn it off with the eye icon next to the filter in the Webcam's **Filters** window |

## 💡 Lessons learned

- **No GPU encoding:** OBS only offered x264 until the Intel media driver was installed. The Iris Xe can encode H.264 and HEVC in hardware, but not AV1.
- **QuickSync quality ignored:** OBS reads `qpi`/`qpp`/`qpb` from the encoder settings, not `cqp`. Setting only `cqp` silently gives quality 23.
- **Choppy audio:** a default noise gate stacked with an expander kept cutting in and out on the mic's background noise. Fixed by switching to RNNoise → gain → compressor → limiter.
- **Laggy webcam and lip sync off:** uncompressed 1080p over USB 2.0 tops out at 5 fps. Switching to MJPEG gives 60 fps, and the measured sync offset dropped to within ±30 ms.
- **Background removal plugin removed OBS:** `apt install ./obs-backgroundremoval_*.deb` depends on Ubuntu's `libobs0t64`, which conflicts with the OBS PPA's `obs-studio`, so apt quietly uninstalled OBS. The setup now unpacks just the plugin library into the per-user plugin folder instead.
- **Webcam showed nothing (0 frames):** some USB webcams take about half a second to send their first MJPEG frame, but OBS's auto-reset fired after 5 frame periods (166 ms) and restarted the camera forever. Raising the reset timeout to 60 frames fixed it.

## 👥 Contributors

| Contributor | Role |
|---|---|
| **Shea's Tech** ([@sheastech](https://github.com/sheastech)) | Owner and maintainer, hardware testing |
