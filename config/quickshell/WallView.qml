import QtQuick
import QtQuick.Layouts
import QtQuick.Effects

ColumnLayout {
    id: root
    width: parent ? parent.width : 540
    spacing: 10
    focus: true

    property int sel: initialSel()
    property string query: ""
    property bool ready: false

    function initialSel() {
        for (let i = 0; i < Hub.walls.length; i++) {
            if (Hub.walls[i].path === Hub.activeWall) return i;
        }
        return 0;
    }

    readonly property var filtered: {
        const q = query.trim().toLowerCase();
        if (!q) return Hub.walls;
        return Hub.walls.filter(w => w.name.toLowerCase().indexOf(q) >= 0);
    }

    Component.onCompleted: {
        Hub.refreshWalls();
        syncToActive();
        Qt.callLater(() => srch.forceActiveFocus());
    }
    Connections {
        target: Hub
        function onOpenChanged() {
            if (!Hub.open) { srch.text = ""; syncToActive(); }
            else if (Hub.tab === "wall") Hub.refreshWalls();
        }
        function onActiveWallChanged() { syncToActive(); }
        function onWallsChanged() {
            if (root.sel >= root.filtered.length) root.sel = Math.max(0, root.filtered.length - 1);
            syncToActive();
        }
    }
    Timer { id: animReady; interval: 60; onTriggered: root.ready = true }
    onActiveFocusChanged: if (activeFocus) srch.forceActiveFocus()

    function syncToActive() {
        for (let i = 0; i < filtered.length; i++) {
            if (filtered[i].path === Hub.activeWall) { sel = i; return; }
        }
        if (sel >= filtered.length) sel = 0;
    }

    function move(d) {
        if (!filtered.length) return;
        sel = (sel + d + filtered.length) % filtered.length;
    }

    function ringOffset(i, cur, n) {
        let d = i - cur;
        if (n > 2) {
            if (d > n / 2) d -= n;
            if (d < -n / 2) d += n;
        }
        return d;
    }

    Keys.onLeftPressed: move(-1)
    Keys.onRightPressed: move(1)
    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onSpacePressed: if (filtered.length) Hub.applyWall(filtered[sel].path)
    Keys.onReturnPressed: if (filtered.length) { Hub.applyWall(filtered[sel].path); Hub.close(); }
    Keys.onEscapePressed: Hub.close()
    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_Slash) { srch.forceActiveFocus(); e.accepted = true; }
        else if (e.key === Qt.Key_S || e.key === Qt.Key_R) { Hub.run("velvet-wall random"); e.accepted = true; }
        else if (e.key === Qt.Key_M) { Hub.cycleThemeMode(); e.accepted = true; }
        else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) {
            const idx = e.key - Qt.Key_1;
            if (idx < filtered.length) { sel = idx; e.accepted = true; }
        }
    }

    // ---- Animated 60fps Coverflow Carousel (appears directly in place, zero slide-in on open!) ----
    Item {
        id: stage
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(146)
        width: root.width
        clip: true
        onWidthChanged: if (width > 0 && !root.ready) animReady.restart()

        readonly property int n: root.filtered.length
        readonly property real cardW: Theme.px(222)
        readonly property real cardH: Theme.px(126)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            property real accum: 0
            onWheel: w => {
                accum += w.angleDelta.y !== 0 ? w.angleDelta.y : w.angleDelta.x;
                if (accum >= 80) { root.move(-1); accum = 0; }
                else if (accum <= -80) { root.move(1); accum = 0; }
            }
        }

        Repeater {
            model: root.filtered
            delegate: Item {
                id: card
                required property var modelData
                required property int index

                readonly property int off: root.ringOffset(index, root.sel, stage.n)
                readonly property int absOff: Math.abs(off)
                readonly property bool isCenter: off === 0
                readonly property bool isApplied: modelData.path === Hub.activeWall

                width: stage.cardW
                height: stage.cardH
                anchors.verticalCenter: parent.verticalCenter
                x: (stage.width - width) * 0.5 + off * Theme.px(148)
                scale: isCenter ? 1.0 : (absOff === 1 ? 0.76 : 0.54)
                opacity: isCenter ? 1.0 : (absOff === 1 ? 0.78 : 0.0)
                z: 10 - absOff
                visible: absOff <= 1 || opacity > 0.01

                Behavior on x       { enabled: root.ready; NumberAnimation { duration: Hub.isInstant ? 1 : (Hub.animDur + 80); easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }
                Behavior on scale   { enabled: root.ready; NumberAnimation { duration: Hub.isInstant ? 1 : (Hub.animDur + 80); easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }
                Behavior on opacity { enabled: root.ready; NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }

                // Opaque rounded backing (prevents side cards bleeding through during async decode)
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: Theme.surface
                }

                Rectangle {
                    id: maskRect
                    anchors.fill: parent
                    radius: Theme.rCard
                    visible: false
                    layer.enabled: true
                    layer.smooth: true
                }

                // Cached 480x270 JPEG thumbnail (~10 KB, instant display!)
                Image {
                    id: thumb
                    anchors.fill: parent
                    source: "file://" + (card.modelData.thumb || card.modelData.path)
                    sourceSize: Qt.size(480, 270)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: false
                    cache: true
                    smooth: true
                    mipmap: true
                    layer.enabled: true
                    layer.smooth: true
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: maskRect
                    }
                }

                // Crisp frame ring: luminous Matugen accent on selected, delicate hairline on side cards
                Rectangle {
                    anchors.fill: parent
                    radius: Theme.rCard
                    color: Qt.rgba(Theme.bgBase.r, Theme.bgBase.g, Theme.bgBase.b, card.isCenter ? 0.0 : 0.08)
                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                }

                // Small borderless wallpaper name directly on the bottom of the selected image
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    text: card.modelData.name.replace(/-/g, " ")
                    color: "#f4f4f6"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(9)
                    font.weight: Font.Medium
                    font.capitalization: Font.Capitalize
                    font.letterSpacing: 0.35
                    opacity: card.isCenter ? 0.92 : 0.0
                    Behavior on opacity { NumberAnimation { duration: Hub.animFast; easing.type: Easing.OutCubic } }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (card.isCenter) { Hub.applyWall(card.modelData.path); Hub.close(); }
                        else root.sel = card.index;
                    }
                }
            }
        }
    }

    // Morphing pagination dots
    Row {
        visible: root.filtered.length > 1
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: -4
        spacing: 5
        Repeater {
            model: root.filtered.length
            delegate: Rectangle {
                required property int index
                readonly property bool act: index === root.sel
                height: 4
                width: act ? 16 : 4
                radius: 2
                color: act ? Theme.primary : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.22)
                Behavior on width { NumberAnimation { duration: Hub.animDur; easing.type: Hub.animEase; easing.overshoot: Hub.animOver } }
                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -4
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sel = index
                }
            }
        }
    }

    // Bottom Control Strip
    RowLayout {
        Layout.fillWidth: true; spacing: 8

        Rectangle {
            Layout.fillWidth: true; Layout.preferredHeight: Theme.px(28); radius: height / 2; color: Theme.cardBg
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 6
                SysIcon { name: "system-search-symbolic"; size: 11; color: Theme.fgMuted }
                TextInput {
                    id: srch; Layout.fillWidth: true; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10); clip: true; focus: true
                    Component.onCompleted: Qt.callLater(() => forceActiveFocus())
                    onTextChanged: { root.query = text; root.sel = 0; }
                    Keys.onLeftPressed: root.move(-1)
                    Keys.onRightPressed: root.move(1)
                    Keys.onUpPressed: root.move(-1)
                    Keys.onDownPressed: root.move(1)
                    Keys.onReturnPressed: if (root.filtered.length) { Hub.applyWall(root.filtered[root.sel].path); Hub.close(); }
                    Keys.onEnterPressed: if (root.filtered.length) { Hub.applyWall(root.filtered[root.sel].path); Hub.close(); }
                    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
                    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
                    Keys.onEscapePressed: Hub.close()
                    Keys.onPressed: e => {
                        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_Space && root.filtered.length) { Hub.applyWall(root.filtered[root.sel].path); e.accepted = true; }
                        else if ((e.modifiers & Qt.ControlModifier) && (e.key === Qt.Key_S || e.key === Qt.Key_R)) { Hub.run("velvet-wall random"); e.accepted = true; }
                        else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_M) { Hub.cycleThemeMode(); e.accepted = true; }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; visible: !srch.text; text: "Search…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
                }
                Text { text: root.filtered.length; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
            }
        }

        Rectangle {
            implicitWidth: Theme.px(66); height: Theme.px(28); radius: height / 2; color: shM.containsMouse ? Theme.hoverBg : Theme.cardBg
            scale: shM.pressed ? 0.96 : 1.0
            Behavior on color { ColorAnimation { duration: Hub.animFast } }
            Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }
            Text { anchors.centerIn: parent; text: "Shuffle"; color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); font.weight: Font.Medium }
            MouseArea { id: shM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Hub.run("velvet-wall random"); Hub.close(); } }
        }

        Rectangle {
            implicitWidth: Theme.px(62); height: Theme.px(28); radius: height / 2; color: Theme.primary
            scale: apM.pressed ? 0.96 : 1.0
            Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }
            Text { anchors.centerIn: parent; text: "Apply"; color: Theme.primaryText; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); font.weight: Font.Bold }
            MouseArea { id: apM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: if (root.filtered.length) { Hub.applyWall(root.filtered[root.sel].path); Hub.close(); } }
        }
    }
}
