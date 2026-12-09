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

## Supported operating systems

| Operating system | Setup script | How OBS is installed | Status |
|---|---|---|---|
| **Ubuntu 26.04 LTS** | `setup/ubuntu-26.04.sh` | Official OBS PPA (`ppa:obsproject/obs-studio`) | ✅ Tested on this machine |
| **Red Hat Enterprise Linux 10.2** | `setup/rhel-rocky-10.sh` | Flatpak from Flathub | ⚠️ Not yet tested on real hardware |
| **Rocky Linux 10** | `setup/rhel-rocky-10.sh` | Flatpak from Flathub | ⚠️ Not yet tested on real hardware |

Other versions and other distros are not supported. The scripts check the OS and stop if it doesn't match.

## Quick start (new install)

**1. Get the repo.**

```bash
git clone https://github.com/learnlinuxforwork/OBS.git ~/OBS
cd ~/OBS
```

**2. Run the script for your OS.** Make sure OBS is closed first.

```bash
./setup/ubuntu-26.04.sh
```

```bash
./setup/rhel-rocky-10.sh
```

**3. Open OBS.** On RHEL or Rocky, start it with `flatpak run com.obsproject.Studio`.

**4. Finish two steps by hand.** Logins aren't stored in this repo, so you need to:
- connect YouTube under **Settings → Stream**
- choose your screen in the **Screen Capture** source when OBS asks

If the Intel GPU encoder isn't detected, rerun the script with `--cpu-encoder`. That records with x264 on the CPU instead.

## What each script does

| Step | Ubuntu 26.04 | RHEL 10.2 / Rocky 10 |
|---|---|---|
| Installs OBS | `obs-studio` from the OBS PPA | `com.obsproject.Studio` from Flathub |
| Installs Intel GPU encoding | `intel-media-va-driver-non-free`, `libmfx-gen1.2` | Flatpak `org.freedesktop.Platform.VAAPI.Intel` extension |
| Config location | `~/.config/obs-studio` | `~/.var/app/com.obsproject.Studio/config/obs-studio` |
| Audio encoder | FDK AAC 320 kbps | FFmpeg AAC 320 kbps (Flatpak OBS has no FDK) |
| Keeps existing logins | Yes | Yes |
| Backs up the old config first | Yes, to `~/obs-config-before-restore-*.tar.gz` | Yes, to `~/obs-config-before-restore-*.tar.gz` |

## The backup file

`backup/obs-config-backup-2026-10-04-nosecrets.tar.gz` is a full copy of the working config, with secrets removed.

It contains:
- the profile and recording settings
- the scene, mic filters and webcam source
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

## Hardware this is tuned for

| Part | Details |
|---|---|
| Laptop | Clevo NS5x/NS7xPU chassis |
| CPU | 12th Gen Intel Core i5-1240P (Alder Lake, 16 threads) |
| GPU | Intel Iris Xe (Alder Lake-P GT2), integrated |
| RAM | 64 GB |
| Display | 1920×1080 @ 60 Hz |
| Webcam + mic | **NexiGo N960E FHD Webcam** (USB ID `3443:960e`), USB 2.0 |

The mic and webcam sources point at the NexiGo by its device name. With a different camera or mic, reselect them in the source properties.

## Settings

| Area | Setting |
|---|---|
| Video | 1920×1080 base and output, 60 fps, NV12, Rec. 709 partial range |
| Recording | Hybrid MP4 (crash-safe), saved to `~/Videos` |
| Video encoder | Intel QuickSync H.264: CQP 20, TU4 (balanced), High profile, 2 s keyframes, 3 B-frames |
| Audio | 320 kbps AAC, 48 kHz stereo |
| Mic filters | RNNoise noise suppression → Gain +15.5 dB → Compressor (4:1, −18 dB) → Limiter (−1 dB) |
| Mic level | Mixer at 0 dB, about −17 LUFS with peaks around −3 dBFS |
| Webcam | V4L2 source, **MJPEG 1920×1080 @ 60 fps**, buffering off |

## Lessons learned

- **No GPU encoding:** OBS only offered x264 until the Intel media driver was installed. The Iris Xe can encode H.264 and HEVC in hardware, but not AV1.
- **QuickSync quality ignored:** OBS reads `qpi`/`qpp`/`qpb` from the encoder settings, not `cqp`. Setting only `cqp` silently gives quality 23.
- **Choppy audio:** a default noise gate stacked with an expander kept cutting in and out on the mic's background noise. Fixed by switching to RNNoise → gain → compressor → limiter.
- **Laggy webcam and lip sync off:** uncompressed 1080p over USB 2.0 tops out at 5 fps. Switching to MJPEG gives 60 fps, and the measured sync offset dropped to within ±30 ms.

## Contributors

| Contributor | Role |
|---|---|
| **Shea's Tech** ([@sheastech](https://github.com/sheastech)) | Owner and maintainer, hardware testing |
