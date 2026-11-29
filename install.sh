#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
UNINSTALL=0

if [ "${1:-}" = "--uninstall" ]; then
    UNINSTALL=1
fi

FLATPAK_DATA="$HOME/.var/app/com.valvesoftware.Steam/data"
FLATPAK_STEAM="$FLATPAK_DATA/Steam"
NATIVE_SHARE="$HOME/.local/share/gs-wrapper"
LOCAL_BIN="$HOME/.local/bin"

detect_native_steam() {
    for d in "$HOME/.local/share/Steam" "$HOME/.steam/steam"; do
        if [ -d "$d/steamapps" ] || [ -d "$d/compatibilitytools.d" ]; then
            printf '%s\n' "$d"
            return 0
        fi
    done
    return 1
}

NATIVE_STEAM="$(detect_native_steam || true)"
HAS_FLATPAK_STEAM=0
if [ -d "$FLATPAK_STEAM" ]; then
    HAS_FLATPAK_STEAM=1
fi

install_compat_tool() {
    local steam_root="$1"
    local dest="$steam_root/compatibilitytools.d/gs-wrapper"
    mkdir -p "$dest"
    install -m 644 "$REPO_DIR/compat-tool/compatibilitytool.vdf" "$dest/compatibilitytool.vdf"
    install -m 644 "$REPO_DIR/compat-tool/toolmanifest.vdf" "$dest/toolmanifest.vdf"
    install -m 755 "$REPO_DIR/compat-tool/gs-wrapper-compat" "$dest/gs-wrapper-compat"
    echo "Installed Steam compatibility tool -> $dest"
}

if [ "$UNINSTALL" -eq 1 ]; then
    rm -f "$LOCAL_BIN/gs-wrapper"
    rm -f "$FLATPAK_DATA/gs-wrapper" "$FLATPAK_DATA/gs-wrapper.qml"
    rm -rf "$FLATPAK_STEAM/compatibilitytools.d/gs-wrapper"
    rm -rf "$NATIVE_SHARE"
    if [ -n "$NATIVE_STEAM" ]; then
        rm -rf "$NATIVE_STEAM/compatibilitytools.d/gs-wrapper"
    fi
    echo "Uninstalled gs-wrapper. (Per-game saved configs in ~/.config/gs-wrapper were kept.)"
    exit 0
fi

# Check mandatory and optional dependencies
MISSING_REQUIRED=0
if ! command -v qs >/dev/null 2>&1; then
    echo "Error: 'qs' (Quickshell) is required but was not found in PATH." >&2
    echo "  Install Quickshell first: https://quickshell.outfoxxed.me/" >&2
    MISSING_REQUIRED=1
fi

if [ "$MISSING_REQUIRED" -ne 0 ]; then
    exit 1
fi

if [ "${XDG_SESSION_TYPE:-}" = "x11" ]; then
    echo "Warning: X11 session detected. gs-wrapper requires a Wayland compositor with wlr-layer-shell support." >&2
elif [[ "${XDG_CURRENT_DESKTOP:-}" == *GNOME* ]]; then
    echo "Warning: GNOME detected. Mutter does not support wlr-layer-shell, so the overlay may not appear." >&2
fi

if ! command -v gamescope >/dev/null 2>&1 && [ "$HAS_FLATPAK_STEAM" -eq 0 ]; then
    echo "Warning: 'gamescope' not found in PATH (needed for Gamescope/FSR toggles)." >&2
fi

MISSING_OPT=()
command -v mangohud >/dev/null 2>&1 || MISSING_OPT+=("mangohud")
command -v gamemoderun >/dev/null 2>&1 || MISSING_OPT+=("gamemoderun")
if [ "${#MISSING_OPT[@]}" -gt 0 ]; then
    echo "Note: optional tools not found (${MISSING_OPT[*]}) — their UI toggles will have no effect until installed."
fi

mkdir -p "$LOCAL_BIN"

PRIMARY_BIN=""

if [ "$HAS_FLATPAK_STEAM" -eq 1 ]; then
    install -m 755 "$REPO_DIR/gs-wrapper" "$FLATPAK_DATA/gs-wrapper"
    install -m 644 "$REPO_DIR/gs-wrapper.qml" "$FLATPAK_DATA/gs-wrapper.qml"
    install_compat_tool "$FLATPAK_STEAM"
    PRIMARY_BIN="$FLATPAK_DATA/gs-wrapper"

    if command -v flatpak >/dev/null 2>&1; then
        flatpak override --user --talk-name=org.freedesktop.Flatpak com.valvesoftware.Steam
        echo "Enabled org.freedesktop.Flatpak talk permission for Flatpak Steam."
    fi
fi

if [ -n "$NATIVE_STEAM" ] || [ "$HAS_FLATPAK_STEAM" -eq 0 ]; then
    mkdir -p "$NATIVE_SHARE"
    install -m 755 "$REPO_DIR/gs-wrapper" "$NATIVE_SHARE/gs-wrapper"
    install -m 644 "$REPO_DIR/gs-wrapper.qml" "$NATIVE_SHARE/gs-wrapper.qml"
    if [ -n "$NATIVE_STEAM" ]; then
        install_compat_tool "$NATIVE_STEAM"
    fi
    if [ -z "$PRIMARY_BIN" ]; then
        PRIMARY_BIN="$NATIVE_SHARE/gs-wrapper"
    fi
fi

ln -sf "$PRIMARY_BIN" "$LOCAL_BIN/gs-wrapper"
echo "Symlinked $LOCAL_BIN/gs-wrapper -> $PRIMARY_BIN"

echo ""
echo "Done! Next steps:"
echo "  1. Restart Steam so it picks up the 'gs-wrapper' compatibility tool."
echo "  2. In Steam -> Settings -> Compatibility, set 'Run other titles with' to 'gs-wrapper'."
echo "  3. For native Linux games, set Launch Options to: $PRIMARY_BIN %command%"
