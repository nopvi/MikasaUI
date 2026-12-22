# Credits and attribution

MikasaUI is a personal desktop setup assembled from custom configuration plus work from the open-source projects below.

## Upstream projects

### Caelestia Shell (GPL-3.0)

- Repository: <https://github.com/caelestia-dots/shell>
- Used as the base for the Hyprland Lua configuration structure under `config/hypr/` (`hyprland.lua`, `variables.lua`, `hyprland/*.lua`, `utils/*.lua`, `scheme/default.lua`).
- The quick settings popup open/close durations and cubic-bezier curves in `config/quickshell/ref/Bar.qml` reproduce the `expressiveDefaultSpatial` and `expressiveDefaultEffects` tokens from Caelestia Shell. The `Caelestia.Config` runtime import was removed so the shell runs without Caelestia installed.

### kew (GPL-2.0+)

- Repository: <https://github.com/ravachol/kew>
- Layout and theme file formats, plus default theme files shipped with the `kew` package.
- `config/kew/layouts/current.layout` and `alt.layout` are custom layouts for MikasaUI.
- `config/kew/themes/kuura.theme` is a custom Kuura palette theme.

### Quickshell

- Project: <https://quickshell.outfoxxed.me>
- Source: <https://github.com/quickshell-mirror/quickshell>
- QtQuick shell toolkit used by `config/quickshell/ref/`.

### LRCLIB

- Website: <https://lrclib.net>
- Community synced-lyrics database queried on demand by `scripts/qs-lyrics`. No lyric text is bundled in this repository; responses are cached locally under `~/.cache/mikasa-ui/lyrics/`.

### rxi/json.lua (MIT)

- Repository: <https://github.com/rxi/json.lua>
- `config/hypr/utils/json.lua` is rxi's single-file JSON library with its MIT header kept intact; it parses optional `toggles.json` overrides for special workspaces.

### Hyprland

- Website: <https://hypr.land>
- Source: <https://github.com/hyprwm/Hyprland>
- Window manager and Lua configuration provider. `config/quickshell/ref/assets/hyprland.svg` is the Hyprland logo mark.

### Hyprbars (BSD-3-Clause)

- Repository: <https://github.com/hyprwm/hyprland-plugins/tree/main/hyprbars>
- Window titlebar decorations and buttons. `scripts/install-hyprbars` builds the upstream plugin revision pinned for Hyprland 0.57.2; the plugin is installed separately under `~/.local/share/mikasa-ui/plugins/`.

### Quickshell SystemTray

- Documentation: <https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.SystemTray/>
- Discovers background applications that register system-tray items and activates them from the MikasaUI app manager.

### Tools and utilities

- [foot](https://codeberg.org/dnkl/foot) — Wayland terminal
- [fuzzel](https://codeberg.org/dnkl/fuzzel) — application launcher
- [fastfetch](https://github.com/fastfetch-cli/fastfetch) — system summary shown in the terminal greeting
- [grim](https://sr.ht/~emersion/grim), [slurp](https://github.com/emersion/slurp), [swappy](https://github.com/jtheoof/swappy) — screenshots and annotation
- [gpu-screen-recorder](https://git.dec05eba.com/gpu-screen-recorder) — screen recording
- [wl-clipboard](https://github.com/bugaevc/wl-clipboard), [cliphist](https://github.com/sentriz/cliphist), [ydotool](https://github.com/ReimuNotMoe/ydotool) — clipboard and paste automation
- [hyprpicker](https://github.com/hyprwm/hyprpicker) — colour picker
- [NetworkManager](https://networkmanager.dev), [BlueZ](https://www.bluez.org), [PipeWire](https://pipewire.org) / WirePlumber, [power-profiles-daemon](https://gitlab.freedesktop.org/upower/power-profiles-daemon), [brightnessctl](https://github.com/Hummer12007/brightnessctl)
- [Polkit GNOME agent](https://gitlab.gnome.org/GNOME/polkit-gnome), [gnome-keyring](https://gitlab.gnome.org/GNOME/gnome-keyring), [trash-cli](https://github.com/andreafrancia/trash-cli)

### Fonts

- [Rubik](https://fonts.google.com/specimen/Rubik) (SIL Open Font License)
- [Material Symbols Rounded](https://fonts.google.com/icons) (Apache License 2.0)
- [JetBrains Mono](https://www.jetbrains.com/lp/mono/) Nerd Font (SIL Open Font License; Nerd Fonts patches)

## Demo media

The following files are included so screenshots and the default shell look complete. They remain the property of their respective creators and are not licensed under MikasaUI's GPL-3.0 license:

- `config/quickshell/ref/assets/wallpaper.png` — anime-style wallpaper; original artist/source unknown.
- `config/quickshell/ref/assets/wallpapers/kuura-*.jpg` — 3840×2160 Kuura-themed color and atmosphere variants upscaled from the bundled wallpaper artwork; the original source note above applies.
- `config/quickshell/ref/assets/cover.jpg` and `cover_blur.jpg` — album artwork for "Kuura" by Claudio Constantini, used as the fallback cover when a player does not provide artwork. The bar pill and sidebar otherwise use the active player's MPRIS artwork.
- The music itself is not included. `scripts/qs-kew` only looks for a track already present in your own music library.

If you are a rights holder and want one of these assets removed, please open an issue.

## License note

The repository as a whole is distributed under GPL-3.0 because the Hyprland Lua configuration is derived from Caelestia Shell (GPL-3.0). kew is GPL-2.0+; the files bundled here are configuration/theme files rather than kew source code.
