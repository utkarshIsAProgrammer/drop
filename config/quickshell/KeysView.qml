import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    width: parent ? parent.width : 570
    spacing: 8
    focus: true

    property string q: ""
    property string cat: "All"
    property int sel: 0
    property int capturingLine: -1

    readonly property var cats: ["All", "Pill", "Apps", "Windows", "System"]

    readonly property var items: {
        const lq = q.trim().toLowerCase();
        return Hub.binds.filter(b => {
            if (cat !== "All" && b.cat !== cat) return false;
            if (!lq) return true;
            return b.label.toLowerCase().indexOf(lq) >= 0
                || b.combo.toLowerCase().indexOf(lq) >= 0
                || b.cat.toLowerCase().indexOf(lq) >= 0;
        });
    }

    Component.onCompleted: {
        Hub.refreshBinds();
        Qt.callLater(() => inp.forceActiveFocus());
    }
    onActiveFocusChanged: if (activeFocus) {
        if (capturingLine >= 0) capArea.forceActiveFocus();
        else inp.forceActiveFocus();
    }
    Connections {
        target: Hub
        function onOpenChanged() { if (!Hub.open) inp.text = ""; }
    }

    function move(d) {
        if (!items.length) return;
        sel = (sel + d + items.length) % items.length;
        lv.positionViewAtIndex(sel, ListView.Contain);
        lv.targetY = lv.contentY;
    }

    function cycleCat(d) {
        const i = cats.indexOf(cat);
        cat = cats[(i + d + cats.length) % cats.length];
        sel = 0;
        lv.targetY = 0;
        lv.positionViewAtBeginning();
    }

    function formatKeyEvent(e) {
        const k = e.key;
        if (k === Qt.Key_Control || k === Qt.Key_Shift || k === Qt.Key_Alt ||
            k === Qt.Key_Meta || k === Qt.Key_Super_L || k === Qt.Key_Super_R) return "";

        const parts = [];
        if (e.modifiers & Qt.MetaModifier) parts.push("Super");
        if (e.modifiers & Qt.ControlModifier) parts.push("Ctrl");
        if (e.modifiers & Qt.ShiftModifier) parts.push("Shift");
        if (e.modifiers & Qt.AltModifier) parts.push("Alt");

        let name = "";
        if (k >= Qt.Key_A && k <= Qt.Key_Z) name = String.fromCharCode(k);
        else if (k >= Qt.Key_0 && k <= Qt.Key_9) name = String.fromCharCode(k);
        else if (k === Qt.Key_Space) name = "Space";
        else if (k === Qt.Key_Return || k === Qt.Key_Enter) name = "Return";
        else if (k === Qt.Key_Tab || k === Qt.Key_Backtab) name = "Tab";
        else if (k === Qt.Key_Left) name = "left";
        else if (k === Qt.Key_Right) name = "right";
        else if (k === Qt.Key_Up) name = "up";
        else if (k === Qt.Key_Down) name = "down";
        else if (k === Qt.Key_Print) name = "Print";
        else if (k === Qt.Key_Backspace) name = "BackSpace";
        else if (k === Qt.Key_Delete) name = "Delete";
        else if (k >= Qt.Key_F1 && k <= Qt.Key_F12) name = "F" + (k - Qt.Key_F1 + 1);
        else if (e.text && e.text.trim()) name = e.text.trim();
        if (!name) return "";
        parts.push(name);
        return parts.join(" + ");
    }

    function beginCapture(lineNo) {
        capturingLine = lineNo;
        capArea.forceActiveFocus();
    }

    // Hidden key-capture target (active only while rebinding a shortcut)
    Item {
        id: capArea
        width: 0; height: 0
        Keys.onPressed: e => {
            if (root.capturingLine < 0) return;
            if (e.key === Qt.Key_Escape) {
                root.capturingLine = -1;
                inp.forceActiveFocus();
                e.accepted = true;
                return;
            }
            const combo = root.formatKeyEvent(e);
            if (combo) {
                const ln = root.capturingLine;
                root.capturingLine = -1;
                Hub.rebindKey(ln, combo);
                inp.forceActiveFocus();
            }
            e.accepted = true;
        }
    }

    // ---- Dynamic Category Switcher (←/→ or click) ----
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(28)
        radius: height / 2
        color: Theme.cardBg

        RowLayout {
            anchors.fill: parent
            anchors.margins: 3
            spacing: 2
            Repeater {
                model: root.cats
                delegate: Rectangle {
                    required property string modelData
                    readonly property bool act: root.cat === modelData
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: height / 2
                    color: act ? Theme.primary : (cm.containsMouse ? Theme.hoverBg : "transparent")
                    Behavior on color { ColorAnimation { duration: Hub.animFast } }
                    Text {
                        anchors.centerIn: parent
                        text: modelData
                        color: act ? Theme.primaryText : Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(9)
                        font.weight: act ? Font.DemiBold : Font.Normal
                    }
                    MouseArea {
                        id: cm
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: { root.cat = modelData; root.sel = 0; lv.positionViewAtBeginning(); inp.forceActiveFocus(); }
                    }
                }
            }
        }
    }

    // ---- Autofocused Search Bar ----
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(30)
        radius: height / 2
        color: Theme.cardBg
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 7
            SysIcon { name: "system-search-symbolic"; size: 11; color: Theme.primary }
            TextInput {
                id: inp
                Layout.fillWidth: true
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(10)
                clip: true
                focus: true
                onTextChanged: { root.q = text; root.sel = 0; lv.positionViewAtBeginning(); }
                Keys.onUpPressed: root.move(-1)
                Keys.onDownPressed: root.move(1)
                Keys.onLeftPressed: e => { if (!inp.text) { root.cycleCat(-1); e.accepted = true; } }
                Keys.onRightPressed: e => { if (!inp.text) { root.cycleCat(1); e.accepted = true; } }
                Keys.onReturnPressed: if (root.items.length) root.beginCapture(root.items[root.sel].line)
                Keys.onEnterPressed: if (root.items.length) root.beginCapture(root.items[root.sel].line)
                Keys.onEscapePressed: Hub.close()
                Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
                Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
                Keys.onPressed: e => {
                    if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_J) { root.move(1); e.accepted = true; }
                    else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_K) { root.move(-1); e.accepted = true; }
                }
                Text { anchors.verticalCenter: parent.verticalCenter; visible: !inp.text; text: "Search…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10) }
            }
            Text {
                text: root.capturingLine >= 0 ? "Press keys…" : root.items.length
                color: root.capturingLine >= 0 ? Theme.primary : Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(8)
            }
        }
    }

    // ---- Scrollable Shortcuts List (spacious 290px height, click or Enter to live-rebind!) ----
    ListView {
        id: lv
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(Theme.px(290), Math.max(Theme.px(36), contentHeight))
        clip: true
        spacing: 3
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        property real targetY: 0
        onMovementEnded: targetY = contentY
        Behavior on contentY {
            enabled: !lv.dragging && !Hub.isInstant
            NumberAnimation {
                duration: Hub.animScrollDur
                easing.type: Hub.animScrollEase
                easing.overshoot: 0.75
            }
        }
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: e => {
                const maxY = Math.max(0, lv.contentHeight - lv.height);
                lv.targetY = Math.max(0, Math.min(maxY, lv.targetY - e.angleDelta.y * 0.85));
                lv.contentY = lv.targetY;
            }
        }
        model: root.items

        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool active: index === root.sel
            readonly property bool capturing: root.capturingLine === modelData.line
            width: lv.width
            height: Theme.px(32)
            radius: Theme.rItem
            color: capturing
                ? Theme.activeBg
                : (active ? Theme.hoverBg : (km.containsMouse ? Theme.activeBg : "transparent"))

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 8
                spacing: 8

                Rectangle {
                    width: 5; height: 5; radius: 2.5
                    color: modelData.cat === "Pill" ? Theme.primary
                         : (modelData.cat === "Apps" ? Theme.ok
                         : (modelData.cat === "Windows" ? Theme.secondary : Theme.tertiary))
                }

                Text {
                    Layout.fillWidth: true
                    text: modelData.label
                    color: active || capturing ? Theme.fg : Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(10)
                    font.weight: active ? Font.Medium : Font.Normal
                    elide: Text.ElideRight
                }

                // Live keycap badges OR capture prompt
                Rectangle {
                    visible: capturing
                    implicitWidth: capLbl.implicitWidth + 14
                    height: 20
                    radius: 10
                    color: Theme.primary
                    Text {
                        id: capLbl
                        anchors.centerIn: parent
                        text: "Press new shortcut…"
                        color: Theme.primaryText
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(8)
                        font.weight: Font.Bold
                    }
                }

                Row {
                    visible: !capturing
                    spacing: 3
                    Repeater {
                        model: modelData.combo.split(" + ")
                        delegate: Rectangle {
                            required property string modelData
                            implicitWidth: kt.implicitWidth + Theme.px(10)
                            height: Theme.px(18)
                            radius: Theme.rChip
                            color: active ? Theme.activeBg : Theme.cardBg
                            Text {
                                id: kt
                                anchors.centerIn: parent
                                text: modelData
                                color: modelData === "Super" ? Theme.primary : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sz(8)
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }

            MouseArea {
                id: km
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.sel = index
                onClicked: root.beginCapture(modelData.line)
            }
        }
    }
}
