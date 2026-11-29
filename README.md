# gs-wrapper

A lightweight, Wayland-native pre-launch overlay for **Gamescope**, **FSR / FSR 4 / OptiScaler upscaling**, **VSync/FPS caps**, **MangoHud**, **GameMode**, and **Proton Wayland**—built with [Quickshell](https://quickshell.outfoxxed.me/) (`wlr-layer-shell`).

Designed for Linux desktop setups where you switch between different displays (e.g., a 4K 16:9 desktop monitor and a 16:10 remote streaming seat) without rewriting Steam launch options every time.

<p align="center">
  <img src="docs/screenshot.png" alt="gs-wrapper pre-launch overlay" width="460" />
</p>

## Features

- **Wayland `wlr-layer-shell` overlay** (`PanelWindow` on `WlrLayer.Overlay`): floats centered over tiled or fullscreen windows on Umbriel, Hyprland, Sway, Niri, etc.—no WM window rules required.
- **Active-display physical resolution detection**: reads physical pixels via `hyprctl monitors -j` or Quickshell's `screen.width * devicePixelRatio`, defaulting the FSR output resolution to your active monitor.
- **Per-game remembered settings**: saves your last-used toggles and per-display resolutions under `~/.config/gs-wrapper/games/<app-id>.json`. Switching monitors automatically recomputes smart resolution defaults instead of reusing the wrong aspect ratio.
- **Steam Compatibility Tool included**: wrap all Proton games globally via **Steam → Settings → Compatibility → Run other titles with → `gs-wrapper`** (auto-discovers `Proton-GE Latest`, `GE-Proton*`, or Valve Proton + `SteamLinuxRuntime_4` / `sniper`).
- **Flatpak Steam & native Steam support**: automatically bridges out of the Flatpak sandbox via `flatpak-spawn --host` for the Quickshell overlay while keeping `gamescope` outside `pressure-vessel`.
- **Noctalia theme integration**: automatically reads live palette colors (`~/.config/hypr/hyprtoolkit.conf`), font family, and corner radius scale (`~/.local/state/noctalia/settings.toml`), with clean dark fallbacks when Noctalia isn't installed.

## Upscaling & Launch Options

### Upscaling
- **Proton FSR 4 upgrade (`PROTON_FSR4_UPGRADE=1`)**: Enables Proton's automatic FSR 3.1 → FSR 4 DLL upgrade on supported Proton builds (e.g., Proton-GE / Proton-EM) and AMD GPUs.
  - **FSR 4 watermark / indicator (`FSR4_WATERMARK=1`, `PROTON_FSR4_INDICATOR=1`)**: Optional sub-toggle to display the on-screen FSR 4 status indicator in-game so you can verify the upgrade is active.
- **OptiScaler (`PROTON_USE_OPTISCALER=1`)**: Enables Proton's OptiScaler integration for games that expose DLSS, XeSS, or FSR—allowing you to swap upscalers and tune quality/sharpness live in-game by pressing **`Insert`**.
- **Gamescope FSR upscaling (`-F fsr`)**: Spatial upscaling handled by Gamescope (`-w/-h` game render resolution → `-W/-H` display output resolution). Useful for older titles or native Linux games without built-in temporal upscalers. Automatically recommends a lower render resolution for displays above 1080p (e.g., `2560×1440` → `3840×2160`, `1920×1200` → `2560×1600`, or 2/3 scale on other high-DPI monitors).

### Other Toggles
- **Proton Wayland native**: Sets `PROTON_WAYLAND_NATIVE=1` and `PROTON_ENABLE_WAYLAND=1`.
- **Use Gamescope**: Wraps the game in fullscreen `gamescope` with the chosen render/output resolutions.
- **60 FPS limit + Mesa Vulkan VSync (`fifo`)**: Sets `MESA_VK_WSI_PRESENT_MODE=fifo` and (when Gamescope is enabled) passes `-r 60 --framerate-limit 60`.
- **MangoHud performance overlay**: Passes `--mangoapp` to Gamescope when Gamescope is enabled (falling back to `MANGOHUD=1`), or wraps the launch command with `mangohud` when Gamescope is disabled.
- **GameMode (`gamemoderun`)**: Wraps the launch command with `gamemoderun` to request CPU/GPU performance mode.

## Requirements

- [Quickshell](https://quickshell.outfoxxed.me/) (`qs`)
- `gamescope` (for Flatpak Steam, install `org.freedesktop.Platform.VulkanLayer.gamescope` matching Steam's runtime)
- Wayland compositor with `wlr-layer-shell` support
- Optional: `mangohud` / `mangoapp` (for the MangoHud toggle), `gamemode` (`gamemoderun`), Proton-GE / Proton-EM (for FSR 4 upgrade and OptiScaler)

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
