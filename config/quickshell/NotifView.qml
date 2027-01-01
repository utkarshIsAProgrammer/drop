import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    width: parent ? parent.width : 376
    spacing: 8
    focus: true

    property int sel: 0

    Connections {
        target: Hub
        function onNotifsChanged() {
            if (Hub.notifs.length === 0) root.sel = 0;
            else if (root.sel >= Hub.notifs.length) root.sel = Hub.notifs.length - 1;
        }
    }

    function move(d) {
        if (!Hub.notifs.length) return;
        sel = (sel + d + Hub.notifs.length) % Hub.notifs.length;
        lv.positionViewAtIndex(sel, ListView.Contain);
        lv.targetY = lv.contentY;
    }

    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onReturnPressed: if (Hub.notifs.length) Hub.dismissNotif(Hub.notifs[sel].id)
    Keys.onEnterPressed: if (Hub.notifs.length) Hub.dismissNotif(Hub.notifs[sel].id)
    Keys.onDeletePressed: if (Hub.notifs.length) Hub.dismissNotif(Hub.notifs[sel].id)
    Keys.onPressed: e => {
        if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_J) { move(1); e.accepted = true; }
        else if ((e.modifiers & Qt.ControlModifier) && e.key === Qt.Key_K) { move(-1); e.accepted = true; }
        else if (e.key === Qt.Key_Backspace && Hub.notifs.length) { Hub.dismissNotif(Hub.notifs[sel].id); e.accepted = true; }
        else if (e.key === Qt.Key_D) { Hub.dnd = !Hub.dnd; e.accepted = true; }
        else if (e.key === Qt.Key_C && (e.modifiers & Qt.ShiftModifier)) { Hub.clearNotifs(); e.accepted = true; }
    }
    Keys.onEscapePressed: Hub.close()
    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }

    // ---- Refined Header Bar ----
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 2
        Layout.rightMargin: 2
        spacing: 7

        Text {
            text: "Inbox"
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.sz(12)
            font.weight: Font.DemiBold
        }

        Rectangle {
            visible: Hub.notifs.length > 0
            implicitWidth: cnt.implicitWidth + 10
            height: 16
            radius: 8
            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
            Text {
                id: cnt
                anchors.centerIn: parent
                text: Hub.notifs.length
                color: Theme.primary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(8)
                font.weight: Font.Bold
            }
        }

        Item { Layout.fillWidth: true }

        // Quiet / DND pill
        Rectangle {
            implicitWidth: dndRow.implicitWidth + 16
            height: Theme.px(22)
            radius: height / 2
            color: Hub.dnd ? Theme.primary : (dm.containsMouse ? Theme.hoverBg : "transparent")
            Behavior on color { ColorAnimation { duration: Hub.animFast } }
            Row {
                id: dndRow
                anchors.centerIn: parent
                spacing: 4
                SysIcon {
                    name: Hub.dnd ? "notifications-disabled-symbolic" : "preferences-system-notifications-symbolic"
                    size: 10
                    color: Hub.dnd ? Theme.primaryText : Theme.fgDim
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: Hub.dnd ? "Quiet" : "DND"
                    color: Hub.dnd ? Theme.primaryText : Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(9)
                    font.weight: Hub.dnd ? Font.DemiBold : Font.Normal
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea { id: dm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.dnd = !Hub.dnd }
        }

        // Clear all pill
        Rectangle {
            visible: Hub.notifs.length > 0
            implicitWidth: Theme.px(44)
            height: Theme.px(22)
            radius: height / 2
            color: cm.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.20) : "transparent"
            Behavior on color { ColorAnimation { duration: Hub.animFast } }
            Text {
                anchors.centerIn: parent
                text: "Clear"
                color: cm.containsMouse ? Theme.error : Theme.fgDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.sz(9)
            }
            MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Hub.clearNotifs() }
        }
    }

    // ---- Serene Minimal Empty State (layered concentric halo) ----
    Rectangle {
        visible: Hub.notifs.length === 0
        Layout.fillWidth: true
        Layout.preferredHeight: Theme.px(118)
        radius: Theme.rCard
        color: Theme.cardBg

        Column {
            anchors.centerIn: parent
            spacing: 7

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 48
                height: 48
                Rectangle {
                    anchors.centerIn: parent
                    width: 48; height: 48; radius: 24
                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.07)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 34; height: 34; radius: 17
                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)
                    SysIcon {
                        anchors.centerIn: parent
                        name: Hub.dnd ? "notifications-disabled-symbolic" : "preferences-system-notifications-symbolic"
                        size: 15
                        color: Theme.primary
                    }
                }
            }

            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 2
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Hub.dnd ? "Quiet mode is on" : "Inbox is quiet"
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(11)
                    font.weight: Font.Medium
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Hub.dnd ? "Press D to resume notifications" : "Notifications arrive here automatically"
                    color: Theme.fgMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(9)
                }
            }
        }
    }

    // ---- Clean Scrollable Notification Cards ----
    ListView {
        id: lv
        visible: Hub.notifs.length > 0
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(Theme.px(220), Math.max(Theme.px(46), contentHeight))
        clip: true
        spacing: 5
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        model: Hub.notifs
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
            height: nc.implicitHeight + 16
            radius: Theme.rItem
            color: active ? Theme.hoverBg : (rm.containsMouse ? Theme.activeBg : "transparent")
            Behavior on color { ColorAnimation { duration: Hub.animFast } }

            MouseArea {
                id: rm
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.sel = index
            }

            ColumnLayout {
                id: nc
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 11
                anchors.rightMargin: 9
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        width: 6; height: 6; radius: 3
                        color: modelData.urgency === 2 ? Theme.error : Theme.primary
                    }

                    Text {
                        text: (modelData.app || "System").toUpperCase()
                        color: modelData.urgency === 2 ? Theme.error : Theme.primary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(8)
                        font.weight: Font.Bold
                        font.letterSpacing: 0.4
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: modelData.time
                        color: Theme.fgMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.sz(8)
                    }

                    Rectangle {
                        width: 18; height: 18; radius: 9
                        color: xm.containsMouse ? Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.22) : "transparent"
                        SysIcon {
                            anchors.centerIn: parent
                            name: "window-close-symbolic"
                            size: 9
                            color: xm.containsMouse ? Theme.error : (active || rm.containsMouse ? Theme.fgDim : Theme.fgMuted)
                        }
                        MouseArea {
                            id: xm
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Hub.dismissNotif(modelData.id)
                        }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    text: modelData.summary
                    color: Theme.fg
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(10)
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    visible: !!modelData.body
                    Layout.fillWidth: true
                    Layout.leftMargin: 12
                    text: modelData.body
                    color: Theme.fgDim
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.sz(9)
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
            }
        }
    }
}
