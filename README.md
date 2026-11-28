# gs-wrapper

A lightweight, Wayland-native pre-launch overlay for **Gamescope**, **FSR upscaling**, **VSync/FPS caps**, and **Proton Wayland**—built with [Quickshell](https://quickshell.outfoxxed.me/) (`wlr-layer-shell`).

Designed for Linux desktop setups where you switch between different displays (e.g., a 4K 16:9 desktop monitor and a 16:10 remote streaming seat) without rewriting Steam launch options every time.

## Features

- **Wayland `wlr-layer-shell` overlay** (`PanelWindow` on `WlrLayer.Overlay`): floats centered over tiled or fullscreen windows on Umbriel, Hyprland, Sway, Niri, etc.—no WM window rules required.
- **Active-display physical resolution detection**: reads physical pixels via `hyprctl monitors -j` or Quickshell's `screen.width * devicePixelRatio`, defaulting the FSR output resolution to your active monitor.
- **Per-game remembered settings**: saves your last-used toggles and per-display resolutions under `~/.config/gs-wrapper/games/<app-id>.json`. Switching monitors automatically recomputes smart resolution defaults instead of reusing the wrong aspect ratio.
- **Steam Compatibility Tool included**: wrap all Proton games globally via **Steam → Settings → Compatibility → Run other titles with → `gs-wrapper`** (auto-discovers `Proton-GE Latest`, `GE-Proton*`, or Valve Proton + `SteamLinuxRuntime_4` / `sniper`).
- **Flatpak Steam & native Steam support**: automatically bridges out of the Flatpak sandbox via `flatpak-spawn --host` for the Quickshell overlay while keeping `gamescope` outside `pressure-vessel`.
- **Noctalia theme integration**: automatically reads live palette colors (`~/.config/hypr/hyprtoolkit.conf`), font family, and corner radius scale (`~/.local/state/noctalia/settings.toml`), with clean dark fallbacks when Noctalia isn't installed.

## Requirements

- [Quickshell](https://quickshell.outfoxxed.me/) (`qs`)
- `gamescope` (for Flatpak Steam, install `org.freedesktop.Platform.VulkanLayer.gamescope` matching Steam's runtime)
- Wayland compositor with `wlr-layer-shell` support

## Installation

```bash
git clone https://github.com/tstoddart/gs-wrapper.git
cd gs-wrapper
./install.sh
```

To uninstall:
```bash
./install.sh --uninstall
```

## Usage

### Wrap all Proton games automatically (recommended)
1. Restart Steam after running `./install.sh`.
2. Open **Steam → Settings → Compatibility**.
3. Set **Run other titles with** to **`gs-wrapper`**.

### Wrap a specific game (including native Linux games)
In **Steam → Game Properties → Launch Options**:
- **Flatpak Steam:** `~/.var/app/com.valvesoftware.Steam/data/gs-wrapper %command%`
- **Native Steam:** `~/.local/bin/gs-wrapper %command%`

### Test the overlay from a terminal
```bash
gs-wrapper
```
*(With no command arguments, it opens the overlay and prints the selected JSON config.)*

## Customizing Proton / Runtime paths

`gs-wrapper-compat` auto-detects `Proton-GE Latest` (e.g. via ProtonPlus), versioned `GE-Proton*`, or Valve Proton builds and their matching `SteamLinuxRuntime`. To pin a specific build, create `~/.config/gs-wrapper/compat.env`:

```bash
GS_PROTON_BIN="/path/to/Proton/proton"
GS_SLR_ENTRY="/path/to/SteamLinuxRuntime_4/_v2-entry-point"
```

## License

MIT
