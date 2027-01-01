import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    width: parent ? parent.width : 436
    spacing: 8
    focus: true

    property int sel: 0
    property int wsFilter: 0 // 0 = All, 1..5 = workspace, -1 = Scratchpad

    readonly property var items: {
        if (wsFilter === 0) return Hub.windows;
        if (wsFilter === -1) return Hub.windows.filter(w => w.special);
        return Hub.windows.filter(w => w.ws === wsFilter);
    }

    Component.onCompleted: { Hub.refreshWindows(); Qt.callLater(() => forceActiveFocus()); }

    Connections {
        target: Hub
        function onWindowsChanged() {
            if (root.items.length === 0) root.sel = 0;
            else if (root.sel >= root.items.length) root.sel = root.items.length - 1;
        }
    }

    function move(d) {
        if (!items.length) return;
        sel = (sel + d + items.length) % items.length;
        lv.positionViewAtIndex(sel, ListView.Contain);
        lv.targetY = lv.contentY;
    }
    function cycleWs(d) {
        const opts = [0, 1, 2, 3, 4, 5, -1];
        wsFilter = opts[(opts.indexOf(wsFilter) + d + opts.length) % opts.length];
        sel = 0;
        lv.targetY = 0;
        lv.positionViewAtBeginning();
    }
    function moveWindowToNextWs(w) {
        if (!w) return;
        const safe = String(w.addr).replace(/[^0-9a-fA-Fx]/g, "");
        if (!safe) return;
        const nextWs = w.ws >= 1 ? (w.ws % 5) + 1 : 1;
        Hub.run("hyprctl dispatch 'hl.dsp.window.move({ workspace = " + nextWs + ", window = \"address:" + safe + "\" })'");
        Hub.refreshWindows();
    }

    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onLeftPressed: cycleWs(-1)
    Keys.onRightPressed: cycleWs(1)
    Keys.onReturnPressed: if (items.length) Hub.focusWindow(items[sel].addr)
    Keys.onEnterPressed: if (items.length) Hub.focusWindow(items[sel].addr)
    Keys.onSpacePressed: if (items.length) Hub.focusWindow(items[sel].addr)
    Keys.onDeletePressed: if (items.length) Hub.closeWindow(items[sel].addr)
    Keys.onEscapePressed: Hub.close()
    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
    Keys.onPressed: e => {
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_J) { move(1); e.accepted = true; }
        else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_K) { move(-1); e.accepted = true; }
        else if (e.key === Qt.Key_F && items.length) { Hub.toggleFloatWindow(items[sel].addr); e.accepted = true; }
        else if (e.key === Qt.Key_M && items.length) { moveWindowToNextWs(items[sel]); e.accepted = true; }
        else if (e.key === Qt.Key_X && items.length) { Hub.closeWindow(items[sel].addr); e.accepted = true; }
        else if (e.key === Qt.Key_R) { Hub.refreshWindows(); e.accepted = true; }
        else if (e.key >= Qt.Key_0 && e.key <= Qt.Key_5) { wsFilter = e.key - Qt.Key_0; sel = 0; e.accepted = true; }
    }

    // ---- Interactive Workspace Filter Strip (All | 1..5 with live window counts!) ----
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Theme.px(28)
            radius: height / 2
            color: Theme.cardBg
            RowLayout {
                anchors.fill: parent
                anchors.margins: 3
                spacing: 3
                Repeater {
                    model: [0, 1, 2, 3, 4, 5, -1]
                    delegate: Rectangle {
                        required property int modelData
                        readonly property bool act: root.wsFilter === modelData
                        readonly property int cnt: modelData === 0 ? Hub.windows.length : (modelData === -1 ? Hub.scratchCount : Hub.windows.filter(w => w.ws === modelData).length)
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: height / 2
                        color: act ? Theme.primary : (wfM.containsMouse ? Theme.hoverBg : "transparent")
                        Behavior on color { ColorAnimation { duration: Hub.animFast } }
                        Row {
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: modelData === 0 ? "All" : (modelData === -1 ? "Scratch" : ("WS " + modelData))
                                color: act ? Theme.primaryText : (cnt > 0 ? Theme.fg : Theme.fgMuted)
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sz(9)
                                font.weight: act || cnt > 0 ? Font.DemiBold : Font.Normal
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                visible: cnt > 0
                                text: cnt
                                color: act ? Theme.primaryText : Theme.primary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.sz(8)
                                font.weight: Font.Bold
                                opacity: act ? 0.85 : 0.9
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        MouseArea {
                            id: wfM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { root.wsFilter = modelData; root.sel = 0; }
                        }
                    }
                }
            }
        }
    }

    // ---- Empty state ----
    Rectangle {
        visible: root.items.length === 0
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(92)
        radius: Theme.rCard
        color: Theme.cardBg
        Column {
            anchors.centerIn: parent
            spacing: 4
            SysIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "computer-symbolic"; size: 18; color: Theme.fgMuted }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: root.wsFilter === 0 ? "Clean workspace" : (root.wsFilter === -1 ? "Scratchpad is empty" : ("No windows on WS " + root.wsFilter)); color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(10); font.weight: Font.Medium }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Press Super+Return for terminal"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
        }
    }

    // ---- Rich Interactive Window Cards ----
    ListView {
        id: lv
        visible: root.items.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(Theme.px(230), Math.max(Theme.px(44), contentHeight))
        clip: true
        spacing: Theme.px(5)
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.items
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

        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property bool active: index === root.sel
            width: lv.width
            height: Theme.px(44)
            radius: Theme.rItem
            color: active ? Theme.hoverBg : (rowM.containsMouse ? Theme.activeBg : "transparent")
            scale: rowM.pressed ? 0.985 : 1.0
            Behavior on scale { NumberAnimation { duration: Hub.animFast; easing.type: Hub.animEase } }

            MouseArea {
                id: rowM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: root.sel = index
                onClicked: Hub.focusWindow(modelData.addr)
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 9
                spacing: 10

                // App icon badge
                Rectangle {
                    readonly property string ico: Hub.windowIcon(modelData.cls)
                    Layout.preferredWidth: Theme.px(30)
                    Layout.preferredHeight: Theme.px(30)
                    radius: Theme.rChip
                    color: Theme.activeBg
                    SysIcon {
                        anchors.centerIn: parent
                        name: parent.ico !== "" ? parent.ico : "computer-symbolic"
                        size: parent.ico !== "" ? 18 : 15
                        symbolic: parent.ico === ""
                        color: Theme.fgDim
                    }
                }

                // Title + Class + State tags
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: modelData.title
                        color: active || modelData.focused ? Theme.fg : Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(10)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Row {
                        spacing: 5
                        Text {
                            text: (modelData.cls || "app") + " · WS " + modelData.ws
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(8)
                        }
                        Text {
                            visible: modelData.focused
                            text: "• Active"
                            color: Theme.primary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(8)
                            font.weight: Font.Bold
                        }
                        Text {
                            visible: modelData.floating
                            text: "• Floating"
                            color: Theme.ok
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(8)
                            font.weight: Font.Medium
                        }
                    }
                }

                // Move to next workspace ('m')
                Rectangle {
                    width: Theme.px(24); height: Theme.px(22); radius: Theme.rChip
                    color: mvM.containsMouse ? Theme.activeBg : Theme.hoverBg
                    Text {
                        anchors.centerIn: parent
                        text: "→" + (modelData.ws >= 1 ? (modelData.ws % 5) + 1 : 1)
                        color: mvM.containsMouse ? Theme.primary : Theme.fgDim
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(8)
                        font.weight: Font.Bold
                    }
                    MouseArea {
                        id: mvM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.sel = index
                        onClicked: root.moveWindowToNextWs(modelData)
                    }
                }

                // Toggle float ('f')
                Rectangle {
                    width: Theme.px(22); height: Theme.px(22); radius: Theme.rChip
                    color: flM.containsMouse ? Theme.activeBg : (modelData.floating ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22) : Theme.hoverBg)
                    SysIcon {
                        anchors.centerIn: parent
                        name: "view-restore-symbolic"
                        size: 11
                        color: modelData.floating ? Theme.primary : (flM.containsMouse ? Theme.fg : Theme.fgMuted)
                    }
                    MouseArea {
                        id: flM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.sel = index
                        onClicked: Hub.toggleFloatWindow(modelData.addr)
                    }
                }

                // Close window ('x')
                Rectangle {
                    width: Theme.px(22); height: Theme.px(22); radius: Theme.rChip
                    color: xm.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.25) : Theme.hoverBg
                    SysIcon {
                        anchors.centerIn: parent
                        name: "window-close-symbolic"
                        size: 10
                        color: xm.containsMouse ? Theme.error : Theme.fgMuted
                    }
                    MouseArea {
                        id: xm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: root.sel = index
                        onClicked: Hub.closeWindow(modelData.addr)
                    }
                }
            }
        }
    }

    // Subtle footer hint
    Text {
        visible: root.items.length > 0
        Layout.alignment: Qt.AlignHCenter
        text: "Enter focus · f float · m move ws · x close · ←→ filter"
        color: Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.sz(8)
    }
}
