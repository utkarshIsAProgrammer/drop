pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: t

    // Dynamic Material You tokens (hot-reloaded from ~/.config/quickshell/palette.json — dark & light!)
    property color bgBase: "#0f1014"
    property color surface: "#171920"
    property color surfaceHigh: "#20232d"
    property color surfaceHighest: "#2a2e3b"
    property color primary: "#c8bfff"
    property color primaryText: "#1d1638"
    property color secondary: "#c4c1d8"
    property color tertiary: "#e8b4cc"
    property color fg: "#e8e7ef"
    property color fgDim: "#a4a5b5"
    property color outline: "#2c2f3b"
    property color error: "#f09098"
    property bool loaded: false

    // Smooth global color morph on wallpaper & dark/light switches (instant on initial boot!)
    Behavior on bgBase         { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on surface        { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on surfaceHigh    { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on surfaceHighest { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on primary        { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on primaryText    { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on secondary      { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on tertiary       { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on fg             { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on fgDim          { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }
    Behavior on error          { enabled: t.loaded; ColorAnimation { duration: 280; easing.type: Easing.OutCubic } }

    // Automatic dark/light awareness from generated palette luminance
    readonly property bool isLight: (bgBase.r * 0.299 + bgBase.g * 0.587 + bgBase.b * 0.114) > 0.55
    readonly property color fgMuted: Qt.rgba(fgDim.r, fgDim.g, fgDim.b, isLight ? 0.68 : 0.65)
    readonly property color ok: isLight ? "#1f7a46" : "#8bd5a4"

    // Watery liquid glass: ultra-clear blurred body, liquid theme-tinted selections & wet rim
    property real pillOpacity: 0.6
    readonly property real glassAlpha: Math.max(0.14, Math.min(0.68, pillOpacity * (isLight ? 0.46 : 0.38)))
    readonly property color pillBg: Qt.rgba(bgBase.r, bgBase.g, bgBase.b, glassAlpha)
    readonly property color cardBg: Qt.rgba(0.0, 0.0, 0.0, isLight ? 0.06 : 0.16)
    readonly property color hoverBg: Qt.rgba(0.0, 0.0, 0.0, isLight ? 0.09 : 0.24)
    readonly property color activeBg: Qt.rgba(0.0, 0.0, 0.0, isLight ? 0.13 : 0.34)
    readonly property color waterTop: "transparent"
    readonly property color waterDepth: Qt.rgba(0.0, 0.0, 0.0, isLight ? 0.06 : 0.12)
    readonly property color waterShadow: Qt.rgba(0.0, 0.0, 0.0, isLight ? 0.15 : 0.16)
    readonly property color glassBorder: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.32 : 0.26)
    readonly property color cardBorder: Qt.rgba(primary.r, primary.g, primary.b, isLight ? 0.14 : 0.14)
    readonly property color focusBorder: Qt.rgba(primary.r, primary.g, primary.b, 0.50)

    property string fontFamily: "Adwaita Sans"
    property real fontScale: 1.0
    property real uiScale: 1.0
    function px(n) { return Math.round(n * uiScale); }
    function sz(n) { return Math.max(7, Math.round(n * fontScale * uiScale)); }
    readonly property int rOuter: px(30)
    readonly property int rCard: px(20)
    readonly property int rItem: px(16)
    readonly property int rChip: px(999)

    Process {
        id: palProc
        command: ["sh", "-c", "cat \"$HOME/.config/quickshell/palette.json\" 2>/dev/null || echo '{}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const p = JSON.parse(text);
                    if (p.bg) t.bgBase = p.bg;
                    if (p.surface) t.surface = p.surface;
                    if (p.surfaceHigh) t.surfaceHigh = p.surfaceHigh;
                    if (p.surfaceHighest) t.surfaceHighest = p.surfaceHighest;
                    if (p.primary) t.primary = p.primary;
                    if (p.onPrimary) t.primaryText = p.onPrimary;
                    if (p.secondary) t.secondary = p.secondary;
                    if (p.tertiary) t.tertiary = p.tertiary;
                    if (p.fg) t.fg = p.fg;
                    if (p.fgDim) t.fgDim = p.fgDim;
                    if (p.outline) t.outline = p.outline;
                    if (p.error) t.error = p.error;
                    if (!t.loaded) Qt.callLater(() => { t.loaded = true; });
                } catch (e) {}
            }
        }
    }

    function reload() {
        palProc.running = false;
        palProc.running = true;
    }

    Component.onCompleted: reload()
}
