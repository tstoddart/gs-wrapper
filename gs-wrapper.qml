import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    // Active display metadata passed from gs-wrapper
    property int activeW: parseInt(Quickshell.env("GS_ACTIVE_W")) || 0
    property int activeH: parseInt(Quickshell.env("GS_ACTIVE_H")) || 0
    property string activeName: Quickshell.env("GS_ACTIVE_NAME") || ""
    property string gameName: Quickshell.env("GS_GAME_NAME") || ""
    property bool submitted: false

    // Live Noctalia palette & typography (with sensible dark fallbacks)
    readonly property color colBg: Quickshell.env("GS_COL_BG") || "#1a1b26"
    readonly property color colBase: Quickshell.env("GS_COL_BASE") || "#1a1b26"
    readonly property color colAlt: Quickshell.env("GS_COL_ALT") || "#414868"
    readonly property color colText: Quickshell.env("GS_COL_TEXT") || "#c0caf5"
    readonly property color colOnAccent: Quickshell.env("GS_COL_BRIGHT") || "#1a1b26"
    readonly property color colAccent: Quickshell.env("GS_COL_ACCENT") || "#7aa2f7"
    readonly property color colAccent2: Quickshell.env("GS_COL_ACCENT2") || "#a9b1d6"
    readonly property string fontFamily: Quickshell.env("GS_FONT_FAMILY") || "sans-serif"
    readonly property real radiusScale: {
        var raw = Quickshell.env("GS_RADIUS_SCALE");
        return (raw !== "" && !isNaN(parseFloat(raw))) ? parseFloat(raw) : 1.0;
    }
    readonly property real cardRadius: Math.round(12 * radiusScale)
    readonly property real controlRadius: Math.round(6 * radiusScale)

    readonly property var presets: [
        "3840x2160",
        "2560x1600",
        "2560x1440",
        "1920x1200",
        "1920x1080",
        "1680x1050",
        "1280x800",
        "1280x720"
    ]

    function defaultRenderFor(w, h, fsrOn) {
        if (!fsrOn) return { w: w, h: h };
        if (w >= 3840 && h >= 2160) return { w: 2560, h: 1440 };
        if (w === 2560 && h === 1600) return { w: 1920, h: 1200 };
        if (w <= 1920) return { w: w, h: h };
        return {
            w: Math.floor((w * 2) / 3) & ~1,
            h: Math.floor((h * 2) / 3) & ~1
        };
    }

    function presetModelWith(w, h) {
        var res = w + "x" + h;
        var list = presets.slice();
        if (w > 0 && h > 0 && list.indexOf(res) === -1) {
            list.unshift(res);
        }
        list.push("Custom");
        return list;
    }

    function initFromScreen() {
        var w = activeW;
        var h = activeH;
        if ((w <= 0 || h <= 0) && win.screen) {
            var dpr = win.screen.devicePixelRatio || 1;
            w = Math.round(win.screen.width * dpr);
            h = Math.round(win.screen.height * dpr);
            if (!activeName && win.screen.name) activeName = win.screen.name;
        }
        if (w <= 0 || h <= 0) {
            w = 3840;
            h = 2160;
        }
        activeW = w;
        activeH = h;

        var prev = null;
        var prevRaw = Quickshell.env("GS_PREV_JSON");
        if (prevRaw) {
            try {
                prev = JSON.parse(prevRaw);
            } catch (e) {
                prev = null;
            }
        }

        if (prev) {
            protonWaylandCheck.checked = !!prev.proton_wayland_native;
            protonFsr4Check.checked = !!prev.proton_fsr4_upgrade;
            protonFsr4WatermarkCheck.checked = !!prev.proton_fsr4_watermark;
            protonOptiscalerCheck.checked = !!prev.proton_use_optiscaler;
            useGamescopeCheck.checked = (prev.use_gamescope !== undefined) ? !!prev.use_gamescope : true;
            fpsCapCheck.checked = (prev.fps_cap_vsync !== undefined) ? !!prev.fps_cap_vsync : true;
            useMangohudCheck.checked = !!prev.use_mangohud;
            useGamemodeCheck.checked = !!prev.use_gamemode;
        }

        var sameDisplay = prev && prev.active_w === w && prev.active_h === h;
        var defaultFsr = sameDisplay ? !!prev.use_fsr : (w > 1920);
        useFsrCheck.checked = defaultFsr;

        var render = sameDisplay && prev.render_w && prev.render_h
            ? { w: prev.render_w, h: prev.render_h }
            : defaultRenderFor(w, h, defaultFsr);
        var fsrOut = sameDisplay && prev.fsr_w && prev.fsr_h
            ? { w: prev.fsr_w, h: prev.fsr_h }
            : { w: w, h: h };

        renderWField.text = String(render.w);
        renderHField.text = String(render.h);
        fsrWField.text = String(fsrOut.w);
        fsrHField.text = String(fsrOut.h);

        syncPreset(renderCombo, render.w, render.h);
        syncPreset(fsrCombo, fsrOut.w, fsrOut.h);
    }

    function syncPreset(combo, w, h) {
        var target = w + "x" + h;
        var model = combo.model;
        for (var i = 0; i < model.length; i++) {
            if (model[i] === target) {
                combo.currentIndex = i;
                return;
            }
        }
        combo.currentIndex = model.length - 1;
    }

    function applyPreset(combo, wField, hField) {
        var val = combo.currentText;
        if (!val || val === "Custom") return;
        var parts = val.split("x");
        if (parts.length === 2) {
            wField.text = parts[0];
            hField.text = parts[1];
        }
    }

    function launch() {
        if (submitted) return;
        submitted = true;
        var payload = {
            active_w: activeW,
            active_h: activeH,
            proton_wayland_native: protonWaylandCheck.checked ? 1 : 0,
            proton_fsr4_upgrade: protonFsr4Check.checked ? 1 : 0,
            proton_fsr4_watermark: (protonFsr4Check.checked && protonFsr4WatermarkCheck.checked) ? 1 : 0,
            proton_use_optiscaler: protonOptiscalerCheck.checked ? 1 : 0,
            use_gamescope: useGamescopeCheck.checked ? 1 : 0,
            render_w: parseInt(renderWField.text) || activeW,
            render_h: parseInt(renderHField.text) || activeH,
            use_fsr: (useGamescopeCheck.checked && useFsrCheck.checked) ? 1 : 0,
            fsr_w: parseInt(fsrWField.text) || activeW,
            fsr_h: parseInt(fsrHField.text) || activeH,
            fps_cap_vsync: fpsCapCheck.checked ? 1 : 0,
            use_mangohud: useMangohudCheck.checked ? 1 : 0,
            use_gamemode: useGamemodeCheck.checked ? 1 : 0
        };
        console.info("GS_WRAPPER_RESULT:" + JSON.stringify(payload));
        Qt.quit();
    }

    function cancel() {
        if (submitted) return;
        submitted = true;
        console.info("GS_WRAPPER_CANCELLED");
        Qt.quit();
    }

    PanelWindow {
        id: win
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "noctalia-gs-wrapper"
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        implicitWidth: 460
        implicitHeight: contentCol.implicitHeight + 44
        visible: true

        Component.onCompleted: root.initFromScreen()
        onVisibleChanged: {
            if (!visible && !root.submitted) {
                root.cancel();
            }
        }

        Shortcut {
            sequence: "Escape"
            onActivated: root.cancel()
        }
        Shortcut {
            sequence: "Return"
            onActivated: root.launch()
        }
        Shortcut {
            sequence: "Enter"
            onActivated: root.launch()
        }

        Rectangle {
            anchors.fill: parent
            radius: root.cardRadius
            color: Qt.rgba(root.colBg.r, root.colBg.g, root.colBg.b, 0.94)
            border.color: root.colAccent
            border.width: 1

            ColumnLayout {
                id: contentCol
                anchors.fill: parent
                anchors.margins: 22
                spacing: 12

                // Header
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: root.gameName ? ("Launch: " + root.gameName) : "Gamescope Launch Options"
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 16
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: "Active display: " + (root.activeName ? root.activeName + " — " : "") + root.activeW + "×" + root.activeH
                        color: root.colAccent
                        font.family: root.fontFamily
                        font.pixelSize: 12
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: root.colAlt
                    opacity: 0.6
                }

                // Environment / mode toggles
                CheckBox {
                    id: protonWaylandCheck
                    Layout.fillWidth: true
                    text: "Proton Wayland native (PROTON_WAYLAND_NATIVE / PROTON_ENABLE_WAYLAND)"
                    checked: false
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: protonWaylandCheck.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: protonWaylandCheck.indicator.width + protonWaylandCheck.spacing
                    }
                }

                CheckBox {
                    id: protonFsr4Check
                    Layout.fillWidth: true
                    text: "Proton FSR4 upgrade (PROTON_FSR4_UPGRADE)"
                    checked: false
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: protonFsr4Check.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: protonFsr4Check.indicator.width + protonFsr4Check.spacing
                    }
                }

                CheckBox {
                    id: protonFsr4WatermarkCheck
                    Layout.fillWidth: true
                    Layout.leftMargin: 20
                    text: "FSR4 watermark / indicator (FSR4_WATERMARK / PROTON_FSR4_INDICATOR)"
                    checked: false
                    enabled: protonFsr4Check.checked
                    opacity: enabled ? 1.0 : 0.45
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: protonFsr4WatermarkCheck.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: protonFsr4WatermarkCheck.indicator.width + protonFsr4WatermarkCheck.spacing
                    }
                }

                CheckBox {
                    id: protonOptiscalerCheck
                    Layout.fillWidth: true
                    text: "OptiScaler (PROTON_USE_OPTISCALER — press Insert in-game)"
                    checked: false
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: protonOptiscalerCheck.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: protonOptiscalerCheck.indicator.width + protonOptiscalerCheck.spacing
                    }
                }

                CheckBox {
                    id: useGamescopeCheck
                    text: "Use Gamescope"
                    checked: true
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: useGamescopeCheck.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: useGamescopeCheck.indicator.width + useGamescopeCheck.spacing
                    }
                }

                CheckBox {
                    id: fpsCapCheck
                    text: "60 FPS limit + Mesa Vulkan VSync (fifo)"
                    checked: true
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: fpsCapCheck.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: fpsCapCheck.indicator.width + fpsCapCheck.spacing
                    }
                }

                CheckBox {
                    id: useMangohudCheck
                    text: "MangoHud performance overlay"
                    checked: false
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: useMangohudCheck.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: useMangohudCheck.indicator.width + useMangohudCheck.spacing
                    }
                }

                CheckBox {
                    id: useGamemodeCheck
                    text: "GameMode (gamemoderun)"
                    checked: false
                    font.family: root.fontFamily
                    contentItem: Text {
                        text: useGamemodeCheck.text
                        color: root.colText
                        font.family: root.fontFamily
                        font.pixelSize: 13
                        verticalAlignment: Text.AlignVCenter
                        leftPadding: useGamemodeCheck.indicator.width + useGamemodeCheck.spacing
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: root.colAlt
                    opacity: 0.6
                }

                // Native (game/render) resolution
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    enabled: useGamescopeCheck.checked
                    opacity: enabled ? 1.0 : 0.45

                    Text {
                        text: "Native (game render) resolution"
                        color: root.colAccent2
                        font.family: root.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        ComboBox {
                            id: renderCombo
                            Layout.preferredWidth: 150
                            font.family: root.fontFamily
                            font.pixelSize: 13
                            model: root.presetModelWith(root.activeW, root.activeH)
                            onActivated: root.applyPreset(renderCombo, renderWField, renderHField)
                        }

                        TextField {
                            id: renderWField
                            Layout.fillWidth: true
                            placeholderText: "Width"
                            inputMethodHints: Qt.ImhDigitsOnly
                            font.family: root.fontFamily
                            font.pixelSize: 13
                            color: root.colText
                            background: Rectangle {
                                color: Qt.rgba(root.colAlt.r, root.colAlt.g, root.colAlt.b, 0.45)
                                border.color: renderWField.activeFocus ? root.colAccent : root.colAlt
                                radius: root.controlRadius
                            }
                            onTextEdited: root.syncPreset(renderCombo, parseInt(text) || 0, parseInt(renderHField.text) || 0)
                        }

                        Text {
                            text: "×"
                            color: root.colAccent2
                            font.family: root.fontFamily
                            font.pixelSize: 14
                        }

                        TextField {
                            id: renderHField
                            Layout.fillWidth: true
                            placeholderText: "Height"
                            inputMethodHints: Qt.ImhDigitsOnly
                            font.family: root.fontFamily
                            font.pixelSize: 13
                            color: root.colText
                            background: Rectangle {
                                color: Qt.rgba(root.colAlt.r, root.colAlt.g, root.colAlt.b, 0.45)
                                border.color: renderHField.activeFocus ? root.colAccent : root.colAlt
                                radius: root.controlRadius
                            }
                            onTextEdited: root.syncPreset(renderCombo, parseInt(renderWField.text) || 0, parseInt(text) || 0)
                        }
                    }
                }

                // FSR upscaling
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    enabled: useGamescopeCheck.checked
                    opacity: enabled ? 1.0 : 0.45

                    CheckBox {
                        id: useFsrCheck
                        text: "Use FSR upscaling"
                        checked: true
                        font.family: root.fontFamily
                        onToggled: {
                            var rec = root.defaultRenderFor(root.activeW, root.activeH, checked);
                            renderWField.text = String(rec.w);
                            renderHField.text = String(rec.h);
                            root.syncPreset(renderCombo, rec.w, rec.h);
                        }
                        contentItem: Text {
                            text: useFsrCheck.text
                            color: root.colText
                            font.family: root.fontFamily
                            font.pixelSize: 13
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: useFsrCheck.indicator.width + useFsrCheck.spacing
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        enabled: useGamescopeCheck.checked && useFsrCheck.checked
                        opacity: enabled ? 1.0 : 0.45

                        Text {
                            text: "FSR output resolution (defaults to active display)"
                            color: root.colAccent2
                            font.family: root.fontFamily
                            font.pixelSize: 12
                            font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            ComboBox {
                                id: fsrCombo
                                Layout.preferredWidth: 150
                                font.family: root.fontFamily
                                font.pixelSize: 13
                                model: root.presetModelWith(root.activeW, root.activeH)
                                onActivated: root.applyPreset(fsrCombo, fsrWField, fsrHField)
                            }

                            TextField {
                                id: fsrWField
                                Layout.fillWidth: true
                                placeholderText: "Width"
                                inputMethodHints: Qt.ImhDigitsOnly
                                font.family: root.fontFamily
                                font.pixelSize: 13
                                color: root.colText
                                background: Rectangle {
                                    color: Qt.rgba(root.colAlt.r, root.colAlt.g, root.colAlt.b, 0.45)
                                    border.color: fsrWField.activeFocus ? root.colAccent : root.colAlt
                                    radius: root.controlRadius
                                }
                                onTextEdited: root.syncPreset(fsrCombo, parseInt(text) || 0, parseInt(fsrHField.text) || 0)
                            }

                            Text {
                                text: "×"
                                color: root.colAccent2
                                font.family: root.fontFamily
                                font.pixelSize: 14
                            }

                            TextField {
                                id: fsrHField
                                Layout.fillWidth: true
                                placeholderText: "Height"
                                inputMethodHints: Qt.ImhDigitsOnly
                                font.family: root.fontFamily
                                font.pixelSize: 13
                                color: root.colText
                                background: Rectangle {
                                    color: Qt.rgba(root.colAlt.r, root.colAlt.g, root.colAlt.b, 0.45)
                                    border.color: fsrHField.activeFocus ? root.colAccent : root.colAlt
                                    radius: root.controlRadius
                                }
                                onTextEdited: root.syncPreset(fsrCombo, parseInt(fsrWField.text) || 0, parseInt(text) || 0)
                            }
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                // Action buttons
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Item { Layout.fillWidth: true }

                    Button {
                        id: cancelBtn
                        text: "Cancel"
                        font.family: root.fontFamily
                        onClicked: root.cancel()
                        contentItem: Text {
                            text: cancelBtn.text
                            color: root.colText
                            font.family: root.fontFamily
                            font.pixelSize: 13
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            implicitWidth: 90
                            implicitHeight: 34
                            color: cancelBtn.hovered
                                ? Qt.rgba(root.colAlt.r, root.colAlt.g, root.colAlt.b, 0.85)
                                : Qt.rgba(root.colAlt.r, root.colAlt.g, root.colAlt.b, 0.45)
                            border.color: root.colAlt
                            radius: root.controlRadius
                        }
                    }

                    Button {
                        id: launchBtn
                        text: "Launch"
                        font.family: root.fontFamily
                        onClicked: root.launch()
                        contentItem: Text {
                            text: launchBtn.text
                            color: root.colOnAccent
                            font.family: root.fontFamily
                            font.pixelSize: 13
                            font.bold: true
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        background: Rectangle {
                            implicitWidth: 110
                            implicitHeight: 34
                            color: launchBtn.hovered ? root.colAccent2 : root.colAccent
                            radius: root.controlRadius
                        }
                    }
                }
            }
        }
    }
}
