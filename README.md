<div align="center">

<img src="assets/icons/icon_flat.png" alt="Wyrm Desk Logo" width="96" height="96" />

# Wyrm Desk

**A private file & media server that doubles as your ambient desk dashboard.**

[![Latest Release](https://img.shields.io/github/v/release/jydv402/wyrm?color=8CC8DC&label=Latest%20Release&style=flat-square)](https://github.com/jydv402/wyrm/releases/latest)
[![Platform](https://img.shields.io/badge/Platform-Android%20Tablet-F2A768?style=flat-square)](https://github.com/jydv402/wyrm)
[![Self-hosted](https://img.shields.io/badge/Self--hosted-LAN%20only-8CC8DC?style=flat-square)](#-sharing-on-your-terms)
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)

<br/>

[**Download Latest APK**](https://github.com/jydv402/wyrm/releases/latest) • [**Screenshots**](#-interface-showcase) • [**Features**](#-features) • [**Quick Start**](#-quick-start) • [**Architecture**](#-under-the-hood)

<br/>

</div>

---

## ✦ The Pitch

> **Your tablet is a private cloud with a clock on it.**

Have an Android tablet sitting in a drawer? Put it on your desk and it becomes two things at once: **a self-hosted file and media server** for everything on your home Wi-Fi, and **a calm ambient dashboard** for your day.

Open a browser on any phone or laptop and you are inside the tablet. Browse folders, upload files, rename or move them, copy a direct link, or send a video to a media player. There is nothing to install on the client, no account to create, and no cloud in the middle. When the transfer is done, the same screen goes back to being a beautiful clock, habit heatmap, calendar and task list.

**No cloud. No accounts. No subscription. Just your files, on your network.**

| Why it clicks | What that means |
|---|---|
| **A server with a face** | The tablet is the server, the admin console, and the dashboard. |
| **Zero-install clients** | Any browser on the LAN becomes a file manager. |
| **Streams, doesn't sync** | Direct HTTP delivery with byte-range seek, no duplicate library. |
| **Private by architecture** | LAN-only, password-gated, and stored on your device. |

| The server, at a glance | |
|---|---|
| **Runs on** | The tablet itself. No NAS, no always-on PC. |
| **Reachable at** | `http://<tablet-ip>:8080` |
| **Transfers** | Streaming uploads · byte-range downloads |
| **Access** | Password + revocable session tokens |
| **Shared scope** | `Download/Wyrm` by default, or the whole device |
| **Clients** | Any browser · any HTTP-capable media player |
| **Cloud dependency** | None |

---

## ✦ Interface Showcase

### Tablet Ambient Dashboard
*A dedicated landscape display featuring a live dynamic clock, habit contribution heatmap, calendar countdown milestones, and priority checklist. The same tablet is hosting the server.*

<img src="public/wyrm_home.png" alt="Tablet Ambient Dashboard" width="100%" />
<br/>

### Demo video
*Resizable cards and auto-scroll, all controlled from the web remote.*
<video src="public/wyrm_demo.mp4" autoplay loop muted playsinline width="100%"></video>
<br/>

### Browser Web Remote Companion
*A zero-install companion hosted directly by the tablet. It includes the full file browser, uploads, downloads, QR links and dashboard controls.*

<img src="public/wyrm_remote.png" alt="Browser Web Remote Companion" width="100%" />

---

## ✦ Features

### 🗂️ A Real File Server, in Your Browser

Your tablet stops being a black hole for files. Point any browser at it and get a working file manager over your local network.

- **A folder, or the whole device.** The default sharing root is `Download/Wyrm`. Flip one setting to browse the entire `/storage/emulated/0` volume instead.
- **Full file management.** Create folders, rename, move, and delete files or whole directory trees from the tablet or the browser.
- **Fast streaming uploads.** Files are written straight to disk instead of being buffered in memory. A hidden temp file plus an atomic rename means half-finished uploads never appear in your folder.
- **No silent overwrites.** Duplicate filenames are automatically kept as `name (1).ext`, `name (2).ext`, and so on.
- **Sort and size up.** Sort by name, modified date, or size, and see file count plus total folder size at a glance.
- **Breadcrumb navigation.** Deep folder trees stay easy to traverse on both the tablet and the remote.

### 🎬 Streaming Without the Wait

This is not a download-the-whole-file-then-press-play box. The server speaks the part of HTTP that media players actually need.

- **Byte-range delivery.** The server answers HTTP `Range` requests, so a player can seek into a large video without fetching everything before the playhead.
- **Bring your own player.** Copy a file's tokenized direct link from the remote and open it in VLC, Infuse, or any player that understands a plain HTTP URL.
- **Media-ready headers.** Correct MIME types and optional inline delivery let images, audio, video, PDFs and text render in the tab or in the player instead of always downloading.
- **Resumable transfers.** Download managers that request byte ranges can pick up where an interrupted transfer stopped.
- **No transcoding tax.** Files are served as they are, so the tablet does not burn CPU re-encoding. Playback support is whatever codecs your player handles.
- **Direct downloads for everything else.** Original filenames, UTF-8 filenames, and proper `Content-Disposition` headers.

### 🔐 Sharing on Your Terms

- **Password-gated by default.** Sharing stays locked until you set a password on the tablet (six characters minimum).
- **Revocable sessions.** Every unlock issues a session token. Change the password and every active session dies immediately.
- **Tokenized QR links.** Hand someone a single file with a QR code instead of your whole server.
- **Path-guarded filesystem.** Every path is normalized and canonicalized. `..` escapes, absolute paths, null bytes, and symlink escapes outside the shared root are rejected.
- **LAN-only by design.** Built for your home or office network. No port forwarding, no UPnP, no cloud relay.
- **All Files Access, explicitly granted.** Android's `MANAGE_EXTERNAL_STORAGE` permission is required and re-checked when the app resumes.

### 📡 Zero-Install Web Remote Companion

- **Control from any browser.** The tablet hosts an embedded HTTP + WebSocket server on your local Wi-Fi.
- **Flutter everywhere.** The remote is a Flutter WebAssembly build of the same app, bundled inside the tablet APK and served fully offline. The original Vue client remains available at `/legacy/`.
- **Instant QR pairing.** Tap the Wi-Fi pill on the tablet, scan the QR code with your phone, and start working. Desktop browsers can simply visit `http://<tablet-ip>:8080`.
- **Live bidirectional sync.** Tasks, habits, calendar, reminders and file revisions update over the WebSocket channel in real time.
- **Same app, different screen.** The remote reuses the desk's design language instead of shipping a second, divergent interface.

### 💾 Backup & Restore, Wirelessly

- **One-tap export on the tablet** straight to its `Downloads` folder.
- **Download or replace the database from the browser**, guarded by the same sharing password.
- **Atomic local document store.** Your data lives in a single JSON database on the device, with no external service in the loop.

### ⏱️ Dynamic Clock & Bedtime Nightstand

- **Multiple clock faces:** a clean digital clock with condensed typography, a discrete analogue instrument dial, and dynamic photographic backdrops.
- **Daylight photography drift:** the clock backdrop shifts subtly throughout the day, from morning fog to daytime warmth, golden hour and midnight calm.
- **Nightstand mode:** an ultra-low-glare, pitch-black amber display for bedside duty with a single tap.
- **Day countdown:** a live pill tracks the hours and minutes remaining today.

### 🌿 Daily Habits with Heatmap Matrix

- **GitHub-style heatmap:** visualize consistency across the month with a seven-row weekday contribution matrix.
- **Streak counters:** track active daily streaks and completion momentum at a glance.
- **One-tap stepping:** check off habits or step multi-count goals directly from the tablet or remotely.

### 📅 Calendar & Countdown Milestones

- **Interactive month view:** fluid month browsing with a configurable week start.
- **Countdown milestones:** pin deadlines, trips, and milestones with live days-remaining badges.
- **Year & quarter progress:** glanceable fraction indicators show current progress through the quarter and year.

### ✅ Priority Task Checklist

- **Three-tier priority system:** color-coded tasks with dedicated `HIGH`, `MED`, and `LOW` tags.
- **Tactile animations:** satisfying completion feedback with instant visual confirmation.

### 🔔 Reminders That Actually Ring

- **On-device scheduling:** one-off and recurring reminders are scheduled locally with Android notifications.
- **A real alarm:** a full-screen ring overlay with a chime, vibration, and screen wake.
- **Snooze or dismiss:** configurable snooze windows from 1 to 120 minutes.
- **Weekday-aware recurrence:** build routines without re-creating the same reminder every day.

### 🔒 Offline-First, End to End

- **Zero cloud, zero accounts.** No sign-up, no sync service, no subscription.
- **Everything on one device.** Your files and your dashboard data stay on the tablet.
- **Nothing leaves the LAN unless you send it.** The server is reachable on your local network while Wyrm Desk is running.

---

## ✦ Quick Start

Five minutes, one tablet, no accounts.

1. **Install Wyrm Desk on your tablet.**
   - Grab the appropriate APK from the [**Releases Page**](https://github.com/jydv402/wyrm/releases/latest):
     - `arm64-v8a`: Most modern tablets (64-bit ARM). Recommended for almost all devices from 2016 onward.
     - `armeabi-v7a`: Older budget or legacy tablets (32-bit ARM, including older Amazon Fire tablets).
     - `x86_64`: Intel or AMD-based devices, ChromeOS, and desktop Android emulators.
     - `universal`: Combined build that works on any device. Choose this if you are unsure about your tablet's processor.
   - Sideload and launch the app on your Android tablet (Android 7.0+ recommended).

2. **Turn it into a server.**
   - Open the **Sharing** card or the Sharing section in Settings.
   - Grant **All Files Access** so the server can read and write your shared folder.
   - Choose the shared root (default: `Download/Wyrm`), or enable device-wide browsing.
   - Set a sharing password of at least six characters.

3. **Connect from your phone or laptop.**
   - Make sure the client device is on the same Wi-Fi network as the tablet.
   - Tap the **Wi-Fi status pill** on the tablet, then scan the QR code or visit `http://<tablet-ip>:8080` in a browser.
   - Browse files, upload, rename, move, delete, or open the dashboard tabs.

4. **Stream something (optional).**
   - In the remote's file browser, copy a file's direct link using its share action.
   - Paste that link into a browser or an HTTP-capable media player such as VLC. Byte-range serving lets you seek without downloading the whole file first.

> **A note on scope:** Wyrm Desk is a LAN server, not an internet-facing cloud. Keep it behind your router and use a real sharing password.

---

## ✦ Under the Hood

| Area | Technology |
|---|---|
| **Framework** | [Flutter](https://flutter.dev) (Dart 3.x, Material 3 Dark) |
| **State Management** | [Flutter Riverpod](https://riverpod.dev) v3 (`Notifier`, `ProviderScope`) |
| **Local Server** | [Shelf](https://pub.dev/packages/shelf) HTTP + WebSockets on local port `8080` (`8081` in debug) |
| **File Transfers** | Streaming uploads to disk, byte-range downloads, MIME inference, path-guarded root |
| **Sharing Auth** | Tablet-set password, constant-time verification, revocable bearer tokens |
| **Web Remote UI** | Flutter Web (WebAssembly) sharing the desk's widgets; the original Vue client is kept at `/legacy/` |
| **Native Remote** | Android flavor, plus Windows, Linux and Web builds from `lib/main_remote.dart` |
| **Persistence** | Atomic local JSON store (`lib/data/app_database.dart`) with a Downloads backup engine |

---

## ✦ Star History

<a href="https://www.star-history.com/?repos=jydv402%2Fwyrm&type=date&logscale=&releases=&legend=bottom-right">
 <picture>
   <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/chart?repos=jydv402/wyrm&type=date&theme=dark&legend=bottom-right" />
   <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/chart?repos=jydv402/wyrm&type=date&legend=bottom-right" />
   <img alt="Star History Chart" src="https://api.star-history.com/chart?repos=jydv402/wyrm&type=date&legend=bottom-right" />
 </picture>
</a>

---

<div align="center">
  <sub>Crafted with passion for ambient desk setups. Star the repository if you find it helpful!</sub>
</div>
