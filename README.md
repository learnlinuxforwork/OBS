# OBS

OBS Studio setup for recording videos to upload to YouTube, tuned for this machine and webcam.

## Hardware

| Part | Details |
|---|---|
| Laptop | Clevo NS5x/NS7xPU chassis |
| CPU | 12th Gen Intel Core i5-1240P (Alder Lake, 16 threads) |
| GPU | Intel Iris Xe (Alder Lake-P GT2), integrated |
| RAM | 64 GB |
| Display | 1920×1080 @ 60 Hz (eDP-1) |
| Webcam + mic | NexiGo N960E FHD Webcam (USB ID `3443:960e`), USB 2.0 |
| OS | Ubuntu 26.04.1 LTS, kernel 7.0, Wayland, PipeWire 1.6 |
| OBS | 32.2.0 |

## Settings

### Video
- Base and output: **1920×1080 @ 60 fps** (no downscaling)
- Color: NV12, Rec. 709, partial range

### Recording
- Output mode: Advanced, format **Hybrid MP4** (crash-safe, uploads directly to YouTube)
- Encoder: **QuickSync H.264** (`obs_qsv11_v2`) on the Iris Xe
  - CQP 20, target usage TU4 (balanced), profile High, keyframe every 2 s, 3 B-frames
- Audio: libfdk AAC **320 kbps**, 48 kHz stereo
- Saved to `~/Videos`

### Microphone (NexiGo built-in mic)
Filter chain on the *Audio Input Capture* source, in order:
1. Noise Suppression: RNNoise
2. Gain: +15.5 dB
3. Compressor: 4:1 ratio, −18 dB threshold, 6 ms attack, 60 ms release
4. Limiter: −1 dB

The mixer volume slider is at 0 dB. Measured loudness is about −17 LUFS with peaks around −3 dBFS.

### Webcam (NexiGo N960E)
- Source: **Video Capture Device (V4L2)**, not the PipeWire camera source (beta)
- Device: `/dev/v4l/by-id/usb-Generic_NexiGo_N960E_FHD_Webcam_200901010001-video-index0`
  (the stable name, so it doesn't pick up the laptop's built-in Chicony camera)
- Format: **MJPEG 1920×1080 @ 60 fps**, buffering off

## Lessons learned

- **VAAPI/QuickSync missing**: OBS only offered x264 until the Intel media driver was installed.
  ```bash
  sudo apt install intel-media-va-driver-non-free libmfx-gen1.2 vainfo
  ```
  The Iris Xe can encode H.264 and HEVC in hardware, but not AV1.
- **QSV quality setting**: OBS's QuickSync encoder reads `qpi`/`qpp`/`qpb` from the encoder JSON, not `cqp`.
  Setting only `cqp` silently gives QP 23.
- **Choppy audio**: a default noise gate stacked with an expander and upward compressor chattered on
  the mic's noise floor. Fixed by switching to RNNoise → gain → compressor → limiter.
- **Laggy webcam / lip sync off**: uncompressed (YUY2) 1080p over USB 2.0 is limited to 5 fps.
  MJPEG runs at 60 fps. The recording then measured within ±30 ms of the audio.

## Install

Close OBS first, then:

```bash
./install.sh
```

The script:
- backs up your current config
- copies in the profile, encoder settings and scene
- keeps any existing YouTube login and stream key

## Not included

These are deliberately left out of this repo:
- YouTube account tokens
- the stream key
- the OBS WebSocket password
- the PipeWire screen-capture restore token

After a fresh install, reconnect your account under **Settings → Stream**, and pick the screen again in the Screen Capture source.
