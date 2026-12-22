# MikasaUI

A blue-toned Hyprland desktop for Linux: a small custom Quickshell shell, matching terminal and launcher themes, and a kew music player layout made for the Kuura palette.

[![License: GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue)](LICENSE)
![Compositor: Hyprland](https://img.shields.io/badge/compositor-Hyprland-4f8cc9)
![Shell: Quickshell](https://img.shields.io/badge/shell-Quickshell-5b9bd5)

**Website:** [nopvi.github.io/MikasaUI](https://nopvi.github.io/MikasaUI/) · [Fiturnya](https://nopvi.github.io/MikasaUI/#fitur) · [Panduan instalasi](https://nopvi.github.io/MikasaUI/#install)

![MikasaUI desktop](assets/screenshots/hero.png)

## About

MikasaUI is a personal Hyprland setup built around a soft blue palette. The bar, quick settings, sidebar, notification centre and lock screen are a compact Quickshell shell written in QML, not a full desktop environment. The Hyprland side uses the Lua configuration provider, and the terminal, launcher and music player are themed to match.

The repository packages the setup as it runs day to day: install it with `install.sh`, adjust the default apps in `variables.lua`, and swap the demo wallpaper for your own. See [Features](#features) for what is included and [Requirements](#requirements) for what needs to be installed first.

**Topics:** `#hyprland` `#quickshell` `#wayland` `#dotfiles` `#kew` `#qml` `#linux-desktop` `#desktop-setup`

## Features

- **Custom Quickshell shell** (`ref`): top bar, media pill, quick settings popups, right sidebar, notification center and lock screen.
- **Terminal startup banner**: fish greets you with a MikasaUI ASCII banner and a compact `fastfetch` summary when `fastfetch` is installed.
- **Top bar**: workspace pills, active window title (click to switch windows), dynamic MPRIS media pill with cover art and synced lyrics, Wi-Fi/Bluetooth/DND indicators, CPU/RAM, battery, volume and clock.
- **Application window controls**: per-window Hyprbars titlebars with minimize and maximize/restore buttons. Minimized windows remain running and can be restored from the window switcher.
- **Background apps**: the top-bar apps icon lists applications registered in the system tray, with **Open** and **Kill** actions for each.
- **Dynamic media pill**: the center pill shows the active MPRIS player's album cover, a play/pause badge and the current lyric line synced to playback. Spotify, kew and other MPRIS players are supported. Lyrics come from a local `.lrc` sidecar next to the track first, then from LRCLIB (cached under `~/.cache/mikasa-ui/lyrics`); instrumentals, unknown tracks and offline sessions fall back to title and artist. While a track plays, the bar periodically checks the player's real MPRIS `Position` so lyrics stay aligned even when Spotify reports a stale position on track changes.
- **Session menu**: the profile icon at the far right of the bar opens Log out, Restart and Shut down actions.
- **Built-in Settings**: full-screen network, Bluetooth, personalization, sound, power, shell and About pages, with saved Wi-Fi and device controls, live wallpaper preview, persistent accent colour and MikasaUI version details.
- **Quick settings popups**: Wi-Fi picker with password prompt, Bluetooth devices, sound output and volume, inline calendar, power profiles and system summary.
- **Fluid panel motion**: the sidebar slides and fades in from the screen edge, quick settings settle into place from the bar, and the recording controls rise from the bottom with matching easing.
- **Sidebar**: quick toggles (Wi-Fi, Bluetooth, flashlight, power saver), media card that uses the current track's artwork with a blurred backdrop, volume and brightness sliders, screenshot and recording buttons with audio modes (mute, system, microphone, system + microphone), a Do Not Disturb switch and the notification centre.
- **Lock screen**: PAM-backed session lock (`WlSessionLock`) with a softly blurred wallpaper, capsule header, large clock and date, and a frosted glass login card with a password visibility toggle.
- **Hyprland in Lua**: window rules, special workspaces, animations, gestures and a full shortcut set built on Hyprland's Lua configuration provider.
- **Frosted-glass windows**: every regular application window is semi-transparent (85% active, 80% inactive by default) with a blurred backdrop behind it, while the window content stays sharp; games, xwayland popups and Quickshell surfaces stay opaque.
- **kew integration**: floating terminal music player with custom layout, Kuura theme and MPRIS controls in the shell.
- **Screenshots and recording**: save straight to the XDG pictures/videos directory (`~/Gambar` and `~/Video` on Indonesian locales, `~/Pictures` and `~/Videos` otherwise), with audio mode choices and a floating pause/resume/stop pill while recording.
- **Small helper scripts**: clipboard history picker, emoji picker, window switcher, session menu, power profile menu, calendar popup and system monitor output.
- **Self-contained configs**: no external Caelestia runtime dependency is required to run the packaged configuration.

## Screenshots

| Desktop with kew | Quick settings |
| --- | --- |
| ![Desktop with kew music player](assets/screenshots/desktop.png) | ![Sound quick settings](assets/screenshots/quick-settings.png) |

| Launcher | Sidebar |
| --- | --- |
| ![Fuzzel launcher](assets/screenshots/launcher.png) | ![Sidebar with capture controls and audio modes](assets/screenshots/sidebar.png) |

| Built-in Settings |
| --- |
| ![MikasaUI built-in Settings showing the Personalization page with wallpaper preview and accent colours](assets/screenshots/settings.png) |

| Synced media pill | Session menu |
| --- | --- |
| ![Media pill showing album art and a synced lyric](assets/screenshots/media-lyrics.png) | ![Session menu with Log out, Restart and Shut down](assets/screenshots/session-menu.png) |

| Lock screen |
| --- |
| ![Lock screen with blurred wallpaper, large clock and frosted login card](assets/screenshots/lock-screen.png) |

<p align="center">
  <img src="assets/screenshots/kew.png" alt="kew music player in the Kuura theme" width="560">
</p>

## Requirements

Tested on Arch Linux / CachyOS with Hyprland `0.57.2` (Lua config provider), Quickshell `0.3.2`, kew `4.4.5`, Qt 6 and a 1920x1080 display.

The Hyprland configuration uses `hyprland.lua`, so a Hyprland build with the Lua config provider is required.
Per-window controls use Hyprbars built against Hyprland `0.57.2`; install it with `~/.local/bin/install-hyprbars` after the MikasaUI installer. The build requires Git, Make, a C++ compiler, `pkg-config`, and matching Hyprland development files.

### Packages (Arch Linux / CachyOS)

```bash
sudo pacman -S --needed \
  base-devel git pkgconf \
  hyprland quickshell foot fuzzel kew \
  grim slurp swappy gpu-screen-recorder hyprpicker \
  wl-clipboard cliphist ydotool libnotify \
  wireplumber libpulse networkmanager bluez-utils \
  power-profiles-daemon brightnessctl \
  polkit-gnome gnome-keyring trash-cli \
  python jq procps-ng util-linux xdg-user-dirs \
  ttf-rubik-vf ttf-material-symbols-variable ttf-jetbrains-mono-nerd
```

Optional applications referenced by the default keybinds and rules: `firefox`, `codium`, `thunar`, `btop`, `fastfetch`, `spicetify` and Spotify. The helper scripts fall back to system binaries when `~/.local/opt/quickshell` or `~/.local/opt/kew` are not present.

Other distributions work if the equivalent commands are available, but note that:

- `~/.config/quickshell/ref/pam/qs-lock` includes `/etc/pam.d/system-auth`, which is Arch-specific. Adjust it for your distro's PAM layout.
- Package names and paths for Polkit/GeoClue agents differ between distributions; startup commands are guarded so missing optional agents are simply skipped.

## Installation

```bash
git clone https://github.com/nopvi/MikasaUI.git
cd MikasaUI
./install.sh
```

The installer:

- checks for required commands and warns about missing optional tools and fonts;
- copies `config/hypr` to `~/.config/hypr`, `config/quickshell/ref` to `~/.config/quickshell/ref`, `config/foot`, `config/fuzzel`, the fish greeting to `~/.config/fish/functions/fish_greeting.fish` and the kew layout/theme files to `~/.config/kew`;
- installs the helper scripts into `~/.local/bin`; run `~/.local/bin/install-hyprbars` to build and install the pinned plugin (requires the matching Hyprland development files and a C++ toolchain);
- backs up every path it replaces to `~/.local/state/mikasa-ui/backup-<timestamp>/`;
- keeps your existing `~/.config/hypr/user-vars.lua` and `user-config.lua` overrides.

Useful options:

```bash
./install.sh --dry-run    # show what would be copied or backed up
./install.sh --skip-deps  # skip the dependency check
```

### After installing

1. Log out and back into Hyprland to start everything with the new configuration, or reload in the current session:

   ```bash
   hyprctl reload && ~/.local/bin/qs-ref-restart
   ```

2. Make sure `~/.local/bin` is in your `PATH`. The Hyprland environment config adds it automatically.
3. If kew was used before, it may already have `~/.local/state/kew/kewstaterc` with its own theme selection. Run `kew theme kuura` and select the Kuura theme with the TrueColor colour mode in kew's settings; `kewrc` already points at `kuura` for fresh setups.
4. Confirm your XDG directories with `xdg-user-dir PICTURES` and `xdg-user-dir VIDEOS`. Screenshots are written to the first and recordings to the second.

## Website and GitHub Pages

The Indonesian showcase site lives in `site/` and is deployed automatically by [`.github/workflows/pages.yml`](.github/workflows/pages.yml) whenever the site, screenshots, wallpaper assets, or Pages workflow changes on `main`.

To enable deployment for a fork, open **Settings → Pages**, set the build and deployment source to **GitHub Actions**, and push to `main` (or run **Deploy MikasaUI website** from the Actions tab). The published site is available at `https://<username>.github.io/<repository>/`.

Build the static Pages artifact locally with:

```bash
./scripts/build-pages.sh /tmp/mikasa-pages
```

## Usage

### Top bar

- The **left logo pill** opens fuzzel; **workspace pills** focus their workspace; the **window title pill** opens a window switcher.
- Every application window has a **– / square titlebar control** to minimize or maximize/restore that window. Maximizing keeps the Quickshell bar visible; click the square again to restore the previous size.
- The **apps icon** on the right of the top bar lists background apps that expose a system-tray item; use **Open** to activate one or **Kill** to stop its tray-owning process.
- **Super + H** minimizes the active window; **Super + Shift + H** opens the minimized-window picker. Click the top-bar title to list all windows, including those marked **Minimized**. Selecting one restores it to its original workspace. Minimized windows are parked on `special:qs-minimized`; their original workspace is saved per Hyprland session under `$XDG_RUNTIME_DIR/mikasa-ui/`, so restarting the shell does not lose them.
- The **center media pill** shows the active MPRIS player's cover art and either the current synced lyric line (with track and artist below) or the track title and artist. Left click toggles playback, right click opens/focuses kew. Use `qs -p ~/.config/quickshell/ref ipc call bar refreshLyrics` to retry a lyric lookup.
- The **profile icon** at the far right opens the session menu with Log out, Restart and Shut down.
- **Connectivity icons**: click Wi-Fi or Bluetooth to open their popup, right click to toggle the radio. The power icon opens power profiles; the bell toggles Do Not Disturb.
- **System pill** (CPU/RAM) opens a system summary; the **battery pill** opens power profiles.
- **Volume pill**: click for sound output settings, right click to mute, scroll to change volume.
- **Clock pill** opens the calendar.

### Quick settings popups

Wi-Fi networks can be selected from the popup; secured networks without saved credentials show a password prompt. The Bluetooth popup pairs, connects and disconnects devices. The sound popup switches output devices, changes volume and toggles output/microphone mute. The calendar and power profile pickers work without any external helper window.

### Sidebar (`Super + N`)

The sidebar contains quick toggles (Wi-Fi, Bluetooth, flashlight, power saver), a media card for the active player with its artwork and a blurred backdrop, volume and brightness sliders, capture buttons, a Do Not Disturb switch and the notification centre. Click a notification to dismiss it; the bell action clears all notifications.

The **Screenshot** button closes the sidebar and captures the full screen; right-click it to capture a selected region instead. The **Record** button starts or stops a monitor recording. Pick an audio mode first: **Mute** (no audio), **System** (desktop audio without the microphone), **Mic** (microphone only) or **System+Mic**. While a recording is running (whether started from the sidebar or a shortcut), a floating pill at the bottom of the screen shows the elapsed time and audio mode with **Pause/Resume** and **Stop** buttons. The audio modes are locked while recording, with the active mode highlighted.

### Terminal (`Super + T`)

The default terminal is foot running fish. On startup fish prints the MikasaUI banner from `~/.config/fish/functions/fish_greeting.fish`, followed by a compact system summary if `fastfetch` is installed. Edit or remove that function if you prefer a plain prompt.

### Music player (`kew`)

`Super + M` (or `Super + K`) opens or hides kew as a floating window on the current workspace without switching to a special workspace, so the desktop behind it stays as it is. It launches through `~/.local/bin/qs-kew`, which plays `~/Musik/Claudio Constantini/Kuura/01 - Kuura.mp3` or `~/Music/Claudio Constantini/Kuura/01 - Kuura.mp3` when present and otherwise opens kew normally. Set `KEW_TRACK=/path/to/file` to choose another startup track.

The Kuura layout lives in `~/.config/kew/layouts/current.layout` with the alternate variant in `alt.layout`; the colour theme is `~/.config/kew/themes/kuura.theme`. When hidden, kew is parked on a hidden `special:kew-hidden` placeholder workspace and brought back to the active workspace next time. kew publishes MPRIS metadata (including extracted cover art), which feeds the bar pill and the sidebar media card. Add an `.lrc` file with the same name next to a local track to supply synced lyrics yourself; otherwise `qs-lyrics` looks the track up on LRCLIB.

### Screenshots and screen recording

Screenshots go directly to `xdg-user-dir PICTURES` (no separate subfolder):

- `Print` captures the full screen.
- `Super + Shift + S` captures the screen and opens it in swappy for annotation.
- `Super + Shift + Alt + S` captures a selected region.

Recordings go to `xdg-user-dir VIDEOS`:

- `Ctrl + Alt + R` records the focused monitor.
- `Super + Alt + R` records the focused monitor with desktop audio.
- `Super + Shift + Alt + R` records a selected region.

The sidebar also exposes the recorder with the same audio modes (Mute, System, Mic, System+Mic). While recording, the floating pill at the bottom of the screen provides pause/resume and stop controls and stays in sync even when the recording was started from a shortcut.

Press the same recording shortcut again (or run `~/.local/bin/qs-record` with any argument) to stop. Explicit commands are available for scripting:

```bash
~/.local/bin/qs-record start screen both   # monitor, desktop audio + microphone
~/.local/bin/qs-record toggle-pause
~/.local/bin/qs-record stop
~/.local/bin/qs-record status
```

The active process, output file, paused state, start time, audio mode and capture area are tracked in `$XDG_RUNTIME_DIR/qs-record.state`, so no process-name matching is used. Pausing sends `gpu-screen-recorder` its pause/resume signal, and stopping waits for the encoder to finish saving the file before showing the saved notification.

### Lock screen

`Super + L` locks the session through Quickshell's PAM context, and `Super + Alt + L` restarts the shell and locks again if it was stopped. The lock screen blurs and tints the active wallpaper, shows the current time and date in the same capsule style as the bar, and presents a glass login card for the current user. Type a password and press Enter (or click Unlock); the eye button toggles password visibility, and a failed attempt clears the field with a short inline error. Check that PAM authentication works on your system before relying on it.

### Built-in Settings

Press `Super + I` or choose the gear in the sidebar to open Settings. The Network page scans for Wi-Fi, connects to open and saved networks, and asks for a password when needed. Bluetooth lists nearby devices and supports pairing, connect and disconnect. Personalization selects a local wallpaper for both the desktop and lock screen and offers four saved accent colours. Sound controls output volume and active sink; Power controls brightness and the power profile; Shell sets Do Not Disturb and the default recording audio mode. About shows the MikasaUI build version, Hyprland, Quickshell and kernel versions.

Settings are saved under `$XDG_STATE_HOME/mikasa-ui/settings.json` (or `~/.local/state/mikasa-ui/settings.json` when `XDG_STATE_HOME` is unset). Wallpaper selection stores the local image path; use **Restore default** to switch back to the bundled wallpaper.

### Other helpers

- `Super + Space` opens fuzzel; `Ctrl + Alt + Delete` opens the session menu (lock, suspend, restart, power off, log out).
- `Super + V` opens clipboard history, `Super + Alt + V` deletes an entry, `Ctrl + Shift + Alt + V` pastes the latest entry, and `Super + Period` opens an emoji picker.
- `Super + Shift + C` picks a colour with `hyprpicker` and copies it.
- `Super + R` toggles the `special:todo` workspace, `Super + D` communication apps, `Super + S` the default special workspace, and `Ctrl + Shift + Escape` opens btop on `special:sysmon`.

Quickshell IPC is available for scripting:

```bash
QS="qs -p $HOME/.config/quickshell/ref"
$QS ipc call bar popup sound
$QS ipc call sidebar toggle
$QS ipc call settings page network
$QS ipc call media toggle
$QS ipc call session lock
```

## Keyboard shortcuts

### Shell, capture and media

| Shortcut | Action |
| --- | --- |
| `Super + Space` | Open launcher (fuzzel) |
| `Super + N` / `Super + Shift + N` | Toggle sidebar / Do Not Disturb |
| `Super + I` | Open built-in MikasaUI Settings |
| `Ctrl + Alt + C` | Clear notifications |
| `Super + M` / `Super + K` | Toggle or focus kew music player |
| `Ctrl + Alt + Delete` | Session menu |
| `Super + L` / `Super + Alt + L` | Lock screen / restart shell and lock |
| `Super + Shift + L` | Suspend then hibernate |
| `Ctrl + Super + Alt + R` / `Ctrl + Super + Shift + R` | Restart / stop Quickshell |
| `Super + Alt + F12` | Send a test notification |
| `Print` | Screenshot full screen |
| `Super + Shift + S` | Screenshot and edit in swappy |
| `Super + Shift + Alt + S` | Screenshot region |
| `Ctrl + Alt + R` | Record focused monitor |
| `Super + Alt + R` | Record focused monitor with audio |
| `Super + Shift + Alt + R` | Record region |
| `Super + Shift + C` | Colour picker (`hyprpicker`) |
| `Ctrl + Super + Space` | Play/pause media |
| `Ctrl + Super + Equal` / `Ctrl + Super + Minus` | Next / previous track |
| `Ctrl + Super + Backspace` | Stop playback |
| `Super + Shift + M` | Mute audio output |
| `XF86AudioPlay`, `XF86AudioPause`, `XF86AudioNext`, `XF86AudioPrev`, `XF86AudioStop` | Media keys |
| `XF86AudioMute`, `XF86AudioMicMute`, `XF86AudioRaiseVolume`, `XF86AudioLowerVolume` | Volume keys |
| `XF86MonBrightnessUp`, `XF86MonBrightnessDown` | Brightness keys |
| `Super + V` / `Super + Alt + V` / `Ctrl + Shift + Alt + V` | Clipboard history / delete entry / paste latest |
| `Super + Period` | Emoji picker |

### Workspaces and windows

| Shortcut | Action |
| --- | --- |
| `Super + 1…0` | Focus workspace 1…10 |
| `Super + Alt + 1…0` | Move window to workspace 1…10 |
| `Super + Shift + 1…0` | Move window silently to workspace 1…10 |
| `Ctrl + Super + 1…0` | Focus workspace group 1…10 |
| `Ctrl + Super + Alt + 1…0` | Move window to workspace group 1…10 |
| `Super + Page_Down` / `Page_Up`, `Super + mouse_down` / `mouse_up`, `Ctrl + Super + Right` / `Left` | Next / previous workspace |
| `Ctrl + Super + mouse_down` / `mouse_up` | Next / previous workspace group |
| `Super + Alt + Page_Down` / `Page_Up`, `Ctrl + Super + Shift + Right` / `Left` | Move window to next / previous workspace |
| `Super + S` / `Super + D` / `Super + R` | Toggle special workspace / communication / todo |
| `Super + Alt + M` | Toggle music special workspace (Spotify, Feishin) |
| `Ctrl + Shift + Escape` | Toggle system monitor workspace |
| `Super + Alt + S`, `Ctrl + Super + Shift + Up` | Move window to special workspace |
| `Ctrl + Super + Shift + Down` | Move window from special workspace |
| `Super + Arrows` | Focus window in direction |
| `Super + Shift + Arrows` | Move window in direction |
| `Alt + Tab` / `Shift + Alt + Tab` | Cycle windows forward / backward |
| `Ctrl + Alt + Tab` / `Ctrl + Shift + Alt + Tab` | Cycle window groups |
| `Super + Comma` / `Super + Shift + Comma` / `Super + U` | Toggle group / lock group / ungroup window |
| `Super + Z` (or `Super + left drag`) | Move window |
| `Super + X` (or `Super + right drag`) | Resize window |
| `Super + Minus` / `Super + Equal` | Decrease / increase window width |
| `Super + Shift + Minus` / `Super + Shift + Equal` | Decrease / increase window height |
| `Super + Alt + Left` / `Right` / `Up` / `Down` | Resize window with arrow keys |
| `Ctrl + Super + Backslash` | Center window |
| `Ctrl + Super + Alt + Backslash` | Normalize window (55% x 70%, centered) |
| `Super + Alt + Backslash` | Picture-in-picture |
| `Super + P` | Pin window |
| `Super + F` / `Super + Alt + F` | Fullscreen / bordered maximized |
| `Super + H` / `Super + Shift + H` | Minimize window / open minimized-window picker |
| `Super + Alt + Space` | Toggle floating |
| `Super + Q` | Close window |

### Applications

| Shortcut | Action |
| --- | --- |
| `Super + T` | Terminal (`foot`) |
| `Super + W` | Browser (`firefox`) |
| `Super + C` | Editor (`codium`) |
| `Super + E` | File manager (`thunar`) |
| `Ctrl + Alt + V` | Open sound quick settings |

All bindings and application choices are defined in `~/.config/hypr/variables.lua` and `~/.config/hypr/hyprland/keybinds.lua`.

## Configuration

| Path | Purpose |
| --- | --- |
| `~/.config/hypr/variables.lua` | Gaps, blur, window opacity, shadows, bindings, default apps, cursor settings |
| `~/.config/hypr/user-vars.lua` | Optional table of overrides merged over `variables.lua` |
| `~/.config/hypr/user-config.lua` | Optional Lua file loaded last for raw Hyprland overrides |
| `~/.config/hypr/scheme/current.lua` | Active palette used by Hyprland borders and groups (`default.lua` is the fallback seed) |
| `~/.config/quickshell/ref/Theme.qml` | Colours, fonts and dimensions for the shell UI |
| `~/.config/quickshell/ref/ShellState.qml` | Active MPRIS player selection, playback controls, shared shell state and recording status polling |
| `~/.config/quickshell/ref/Bar.qml` | Top bar, media pill with synced lyrics and quick settings popups |
| `~/.config/quickshell/ref/Sidebar.qml` | Sidebar, sliders, media card, capture controls and notification server |
| `~/.config/quickshell/ref/Settings.qml` | Built-in settings pages for network, devices, wallpaper, sound, power, shell and About |
| `~/.config/quickshell/ref/RecordingOverlay.qml` | Floating recording pill with elapsed time, pause/resume and stop buttons |
| `~/.config/quickshell/ref/LockScreen.qml` | Lock screen session lock and PAM authentication |
| `~/.config/quickshell/ref/LockSurface.qml` | Lock screen layout, blurred wallpaper, clock and password card |
| `~/.config/quickshell/ref/assets/` | Default wallpaper, bundled Kuura 4K wallpaper collection and demo cover art |
| `~/.config/foot/foot.ini`, `kuura.ini` | Default terminal and kew terminal styling |
| `~/.config/fish/functions/fish_greeting.fish` | Terminal startup banner (fish greeting) |
| `~/.config/fuzzel/fuzzel.ini` | Launcher appearance |
| `~/.config/kew/kewrc`, `layouts/`, `themes/` | kew library path, layouts and Kuura theme |

Choose a bundled Kuura wallpaper from **Settings → Personalization → Choose wallpaper → Kuura 4K**, or replace `~/.config/quickshell/ref/assets/wallpaper.png` with your own default wallpaper. Update `cover.jpg` / `cover_blur.jpg` for the sidebar's fallback artwork when a player has no cover. Lyric lookups are cached in `~/.cache/mikasa-ui/lyrics/`; delete that folder to force fresh requests.

### Helper scripts

| Script | Purpose |
| --- | --- |
| `qs` | Quickshell launcher (local build in `~/.local/opt/quickshell`, else system binary) |
| `kew` | kew launcher (local build in `~/.local/opt/kew`, else system binary) |
| `qs-ref-restart`, `qs-ref-stop` | Reload or stop the `ref` Quickshell config |
| `qs-screenshot` | Screenshot helper: `full`, `edit`, `region` |
| `qs-record` | Screen recorder helper: toggle modes `screen`, `sound`, `region`, `region-sound`; explicit `start [screen\|region] [mute\|sound\|mic\|both]`, `pause`, `resume`, `toggle-pause`, `stop`, `status` |
| `qs-settings` | Read and write saved MikasaUI shell preferences |
| `qs-kew`, `qs-kew-toggle` | Start kew with optional default track; show/hide/focus its window |
| `qs-lyrics` | Synced lyric lookup for the media pill: local `.lrc` sidecar first, then LRCLIB with caching |
| `qs-sysinfo` | CPU and RAM summary for the bar |
| `qs-calendar` | Terminal calendar popup |
| `qs-clipboard`, `qs-clipboard-latest` | Clipboard history picker and quick paste |
| `qs-emoji` | Emoji picker |
| `qs-window-menu`, `qs-session-menu`, `qs-power-menu` | Window, session and power profile menus |
| `qs-window-action` | Per-window minimize, maximize/restore and minimized-window state handling |
| `qs-tray-app` | Safely terminate a background app registered in the system tray |
| `install-hyprbars` | Build and install the Hyprbars revision pinned for Hyprland 0.57.2 |
| `qs-ydotoold` | Starts the ydotool daemon socket used for paste shortcuts |

## Repository structure

```text
MikasaUI/
├── assets/screenshots/     # Screenshots used in this README
├── site/                   # Indonesian GitHub Pages showcase
├── config/
│   ├── fish/               # fish shell greeting (MikasaUI banner)
│   ├── foot/               # Terminal themes
│   ├── fuzzel/             # Launcher theme
│   ├── hypr/               # Hyprland Lua configuration
│   ├── kew/                # kew layout and Kuura theme
│   └── quickshell/ref/     # Custom Quickshell shell
├── scripts/                # Helper scripts installed to ~/.local/bin
├── .github/workflows/      # Automatic GitHub Pages deployment
├── CREDITS.md              # Upstream projects and asset notes
├── install.sh              # Installer with backups and dependency checks
├── LICENSE                 # GPL-3.0
└── README.md
```

## Notes and limitations

- The bar, sidebar and lockscreen are written for the first monitor (`Quickshell.screens[0]`).
- Window transparency and blur are applied by Hyprland to all regular app windows, so only the backdrop seen through a window is blurred and the content stays crisp. Fullscreen windows, games, xwayland popups and Quickshell surfaces stay opaque. Adjust `windowOpacity` and `windowInactiveOpacity` in `variables.lua` to taste; `foot.ini` keeps `alpha=1.0` so opacity is not applied twice to terminals.
- The kew layout is tuned for the floating 800x685 window (about 42% x 63% of a 1920x1080 screen). At other resolutions the window rule scales the window, but the terminal layout may need small adjustments.
- `qs-kew` picks up the demo track from German or English `Musik`/`Music` paths; otherwise kew opens with its normal library.
- Lyrics are matched by artist, title, album and duration on LRCLIB. Instrumentals, tracks missing from LRCLIB or offline sessions fall back to the track title and artist; a local `.lrc` sidecar next to the track always takes priority. `qs-lyrics` needs `python3` and network access only for uncached online lookups.
- Quickshell only re-reads the MPRIS `Position` on track, playback-state and seek events, and Spotify can report a position that still belongs to the previous track at those moments. To keep lyrics in sync, the bar polls the active player's `Position` with `busctl` once a second while playing and corrects the lyric clock; `busctl` ships with systemd on Arch Linux.
- `qs-ref-restart` relies on `qs -n` to avoid duplicate instances. If Quickshell is not running, the normal Hyprland autostart command starts it on the next login.
- Default app launchers (`firefox`, `codium`, `thunar`) need to be installed or changed in `variables.lua`.
- Hyprbars is built against Hyprland `0.57.2`; rebuild it after updating Hyprland. `install-hyprbars` refuses other versions so a stale or ABI-incompatible plugin is not installed.

## Credits

MikasaUI builds on the work of these projects (see [CREDITS.md](CREDITS.md) for details):

- [Hyprland](https://hypr.land) — Wayland compositor and Lua configuration API; [Hyprbars](https://github.com/hyprwm/hyprland-plugins/tree/main/hyprbars) provides the per-window titlebar decorations (BSD-3-Clause).
- [Quickshell](https://quickshell.outfoxxed.me) — QtQuick shell toolkit powering the bar, sidebar, notifications and lock screen.
- [Caelestia Shell](https://github.com/caelestia-dots/shell) — base Hyprland Lua configuration and inspiration for the edge-aware panel motion and animation timing (GPL-3.0).
- [rxi/json.lua](https://github.com/rxi/json.lua) — JSON decoder used by the special workspace toggle helper (MIT).
- [kew](https://github.com/ravachol/kew) — terminal music player; layout and theme format, with a custom Kuura layout and theme included here.
- [LRCLIB](https://lrclib.net) — community synced-lyrics database queried on demand by `qs-lyrics`; no lyric text is bundled in this repository.
- [foot](https://codeberg.org/dnkl/foot), [fuzzel](https://codeberg.org/dnkl/fuzzel), [grim](https://sr.ht/~emersion/grim), [slurp](https://github.com/emersion/slurp), [swappy](https://github.com/jtheoof/swappy), [gpu-screen-recorder](https://git.dec05eba.com/gpu-screen-recorder), [wl-clipboard](https://github.com/bugaevc/wl-clipboard), [cliphist](https://github.com/sentriz/cliphist), [ydotool](https://github.com/ReimuNotMoe/ydotool), [hyprpicker](https://github.com/hyprwm/hyprpicker).
- Fonts: [Rubik](https://fonts.google.com/specimen/Rubik), [Material Symbols](https://fonts.google.com/icons) Rounded, [JetBrains Mono](https://www.jetbrains.com/lp/mono/) Nerd Font.
- Demo media: "Kuura" by Claudio Constantini (album art used as demo cover) and the wallpaper artwork, which belongs to its original artist. These assets are included for preview purposes and are not covered by the repository's software license; replace them with your own images if needed.

## License

MikasaUI is released under the [GNU General Public License v3.0](LICENSE), consistent with the Caelestia-derived Hyprland configuration.
