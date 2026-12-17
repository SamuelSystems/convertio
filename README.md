# Convertio

A macOS menu bar app for converting photos, videos and audio files without opening anything.

Drag files from Finder, **shake the mouse**, and a small panel appears next to the cursor. Drop the files on a format and the converted copy is saved next to the original. A notification tells you when it's done.

> **Status: 0.1.0, early preview.** Bug reports are welcome.

## Supported formats

| From  | To |
|-------|----|
| Photo | JPG, PNG, HEIC, TIFF, GIF, WebP* |
| Video | MP4, MOV, WebM*, MKV*, GIF* |
| Audio (or audio from video) | M4A, MP3*, WAV*, AIFF*, FLAC*, OGG* |

\* Requires [ffmpeg](https://ffmpeg.org) (see below). The other formats use built-in macOS frameworks (ImageIO, AVFoundation).

Output files are named after the original. If a file with that name already exists, " 2" is appended.

## Requirements

- macOS 14 Sonoma or later (Apple silicon or Intel)
- ffmpeg, for the formats marked with \*:
  ```sh
  brew install ffmpeg
  ```
  Convertio looks for it in `/opt/homebrew/bin` and `/usr/local/bin`.

## Installation

1. Download `Convertio-x.y.z.zip` from [Releases](../../releases) and unzip it.
2. Move `Convertio.app` to `/Applications`.
3. **First launch:** the app is not notarized by Apple, so macOS will block it. Use either option:
   - Right-click `Convertio.app` → **Open** → **Open**. On recent macOS versions, if there is no Open button, go to **System Settings → Privacy & Security** and click **Open Anyway**.
   - Or in Terminal:
     ```sh
     xattr -dr com.apple.quarantine /Applications/Convertio.app
     ```
4. Allow notifications when asked.
5. If shaking during a drag does nothing, grant Convertio permission in **System Settings → Privacy & Security → Accessibility** (and **Input Monitoring** if listed), then restart the app.

## Usage

1. Start dragging one or more files in Finder.
2. Shake the mouse left and right while still holding the button.
3. Drop the files on a format in the panel.

Click the menu bar icon and choose **Preferences…** to change shake sensitivity and output quality, hide formats you don't use, and enable launch at login.

## Building from source

Requires Xcode 15 or later (Swift 5.9).

```sh
swift build          # debug build
swift test           # tests (video/audio tests are skipped without ffmpeg)
./build_app.sh       # universal release build → dist/Convertio.app + dist/Convertio-<version>.zip
open dist/Convertio.app
```

`BUNDLE_FFMPEG=1 ./build_app.sh` copies your local ffmpeg into the app bundle. Use it only on your own machine: Homebrew's ffmpeg is dynamically linked and GPL-licensed, so it must not be redistributed inside the app.

## Privacy

Convertio runs entirely offline. Files are converted locally and nothing is uploaded anywhere.

## License

[MIT](LICENSE). ffmpeg is not included and is licensed separately.
