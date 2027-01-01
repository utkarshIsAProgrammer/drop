import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    width: parent ? parent.width : 500
    spacing: 8
    focus: true

    property int monthOffset: 0
    property int selDay: -1

    readonly property var todayDate: new Date()
    readonly property var detailDate: selDay > 0
        ? new Date(viewDate.getFullYear(), viewDate.getMonth(), selDay)
        : todayDate

    function isoWeek(dt) {
        const d = new Date(Date.UTC(dt.getFullYear(), dt.getMonth(), dt.getDate()));
        const dayNum = d.getUTCDay() || 7;
        d.setUTCDate(d.getUTCDate() + 4 - dayNum);
        const yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
        return Math.ceil((((d - yearStart) / 86400000) + 1) / 7);
    }
    readonly property var viewDate: new Date(todayDate.getFullYear(), todayDate.getMonth() + monthOffset, 1)
    readonly property bool isCur: monthOffset === 0
    readonly property var days: {
        const first = viewDate.getDay();
        const total = new Date(viewDate.getFullYear(), viewDate.getMonth() + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < first; i++) out.push(0);
        for (let d = 1; d <= total; d++) out.push(d);
        return out;
    }

    Component.onCompleted: { Hub.refreshStats(); Qt.callLater(() => forceActiveFocus()); }
    Keys.onLeftPressed: monthOffset -= 1
    Keys.onRightPressed: monthOffset += 1
    Keys.onUpPressed: monthOffset -= 1
    Keys.onDownPressed: monthOffset += 1
    Keys.onEscapePressed: Hub.close()
    Keys.onTabPressed: e => { Hub.cycleTab(1); e.accepted = true; }
    Keys.onBacktabPressed: e => { Hub.cycleTab(-1); e.accepted = true; }
    Keys.onPressed: e => {
        if (e.key === Qt.Key_BracketLeft || e.key === Qt.Key_H) { monthOffset -= 1; e.accepted = true; }
        else if (e.key === Qt.Key_BracketRight || e.key === Qt.Key_L) { monthOffset += 1; e.accepted = true; }
        else if (e.key === Qt.Key_0) { monthOffset = 0; e.accepted = true; }
        else if (e.key === Qt.Key_R) { Hub.refreshStats(); e.accepted = true; }
        else if (e.key === Qt.Key_N) { noteEdit.forceActiveFocus(); e.accepted = true; }
    }

    component MetricBar: Rectangle {
        property string label: ""; property string value: ""; property real pct: 0; property color barColor: Theme.primary
        Layout.fillWidth: true; Layout.preferredHeight: Theme.px(36); radius: Theme.rItem; color: Theme.cardBg
        ColumnLayout {
            anchors.fill: parent; anchors.leftMargin: 9; anchors.rightMargin: 9; anchors.topMargin: 6; anchors.bottomMargin: 6; spacing: 4
            RowLayout {
                Layout.fillWidth: true
                Text { Layout.fillWidth: true; text: label; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
                Text { text: value; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); font.weight: Font.Medium }
            }
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: 3; radius: 1.5; color: Theme.hoverBg
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, pct)); height: parent.height; radius: 1.5; color: barColor
                    Behavior on width { NumberAnimation { duration: Hub.animDur; easing.type: Hub.animEase } }
                }
            }
        }
    }

    // ---- 2-Column Rich Dashboard (Left: Pulse + Metrics | Right: Calendar + Quick Note) ----
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        // Left Column: CPU Pulse + 2×2 Metrics
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: Theme.px(250)
            spacing: Theme.px(6)

            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: Theme.px(82); radius: Theme.rCard; color: Theme.cardBg; clip: true
                Canvas {
                    id: spark
                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                    height: Theme.px(44); antialiasing: true
                    property var hist: Hub.cpuHist
                    property color col: Theme.primary
                    onHistChanged: requestPaint()
                    onColChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d"); ctx.reset();
                        if (!hist || hist.length < 2) return;
                        const step = width / (hist.length - 1);
                        const maxV = Math.max(30, ...hist);
                        const pts = [];
                        for (let i = 0; i < hist.length; i++) {
                            pts.push({ x: i * step, y: height - (hist[i] / maxV) * (height - 8) - 2 });
                        }
                        function traceCurve() {
                            ctx.moveTo(pts[0].x, pts[0].y);
                            for (let i = 0; i < pts.length - 1; i++) {
                                const mx = (pts[i].x + pts[i + 1].x) * 0.5;
                                const my = (pts[i].y + pts[i + 1].y) * 0.5;
                                ctx.quadraticCurveTo(pts[i].x, pts[i].y, mx, my);
                            }
                            const last = pts[pts.length - 1];
                            ctx.lineTo(last.x, last.y);
                        }
                        const grad = ctx.createLinearGradient(0, 0, 0, height);
                        grad.addColorStop(0, Qt.rgba(col.r, col.g, col.b, 0.30));
                        grad.addColorStop(1, Qt.rgba(col.r, col.g, col.b, 0.0));
                        ctx.beginPath(); traceCurve(); ctx.lineTo(width, height); ctx.lineTo(0, height); ctx.closePath();
                        ctx.fillStyle = grad; ctx.fill();
                        ctx.beginPath(); traceCurve();
                        ctx.strokeStyle = col; ctx.lineWidth = 1.75; ctx.lineCap = "round"; ctx.lineJoin = "round"; ctx.stroke();
                    }
                }

                RowLayout {
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 10
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 1
                        Text { text: "RYZEN 5 5500U"; color: Theme.primary; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
                        Text { text: "up " + Hub.uptimeText + " · " + Hub.tempText; color: Theme.fgDim; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9) }
                    }
                    Text { text: Hub.cpuPct + "%"; color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(18); font.weight: Font.Bold }
                }
            }

            GridLayout {
                Layout.fillWidth: true; columns: 2; columnSpacing: 6; rowSpacing: 5
                MetricBar { label: "MEMORY"; value: Hub.ramText; pct: Hub.ramPct / 100; barColor: Theme.primary }
                MetricBar { label: "STORAGE"; value: Hub.diskText; pct: Hub.diskPct / 100; barColor: Theme.secondary }
                MetricBar { label: "THERMAL"; value: Hub.tempText; pct: Math.min(1, (parseInt(Hub.tempText, 10) || 40) / 95); barColor: Theme.tertiary }
                MetricBar { label: "BATTERY"; value: Hub.hasBat ? (Hub.batLabel + (Hub.charging ? " +" : "")) : "AC"; pct: Hub.hasBat ? Hub.batPct / 100 : 1; barColor: Hub.batPct <= 15 && !Hub.charging ? Theme.error : Theme.ok }
            }

            // Quick Notes Scratchpad (persisted in ~/.local/state/velvet-notes.txt)
            Rectangle {
                Layout.fillWidth: true; Layout.preferredHeight: Theme.px(62); radius: Theme.rItem; color: Theme.cardBg
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 8; spacing: 3
                    RowLayout {
                        Layout.fillWidth: true
                        Text { Layout.fillWidth: true; text: "SCRATCHPAD"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
                        Text { text: "N to type"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8) }
                    }
                    Flickable {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                        contentHeight: noteEdit.contentHeight
                        TextEdit {
                            id: noteEdit
                            width: parent.width
                            text: Hub.noteText
                            color: Theme.fg
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(9)
                            wrapMode: TextEdit.Wrap
                            onTextChanged: if (text !== Hub.noteText) Hub.saveNote(text)
                            Keys.onEscapePressed: root.forceActiveFocus()
                            Text { visible: !noteEdit.text; text: "Jot a quick note…"; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9) }
                        }
                    }
                }
            }
        }

        // Right Column: Month Calendar Card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredWidth: Theme.px(236)
            Layout.fillHeight: true
            radius: Theme.rCard
            color: Theme.cardBg
            ColumnLayout {
                id: cc; anchors.fill: parent; anchors.margins: 10; spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text { text: Qt.formatDate(root.viewDate, "MMMM yyyy"); color: Theme.fg; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(11); font.weight: Font.DemiBold }
                        Text {
                            text: Qt.formatDate(root.detailDate, "dddd, d MMMM yyyy")
                            color: root.selDay > 0 ? Theme.primary : Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(8)
                        }
                        Text {
                            text: "Week " + root.isoWeek(root.detailDate) + " · " + Qt.formatDate(root.detailDate, "yyyy")
                            color: Theme.fgMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.sz(8)
                        }
                    }
                    Rectangle {
                        width: 20; height: 20; radius: 10; color: pM.containsMouse ? Theme.hoverBg : "transparent"
                        SysIcon { anchors.centerIn: parent; name: "pan-start-symbolic"; size: 10; color: Theme.fgDim }
                        MouseArea { id: pM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.monthOffset -= 1 }
                    }
                    Rectangle {
                        width: 20; height: 20; radius: 10; color: nM.containsMouse ? Theme.hoverBg : "transparent"
                        SysIcon { anchors.centerIn: parent; name: "pan-end-symbolic"; size: 10; color: Theme.fgDim }
                        MouseArea { id: nM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.monthOffset += 1 }
                    }
                }
                GridLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true; columns: 7; columnSpacing: 2; rowSpacing: 2
                    Repeater {
                        model: ["S", "M", "T", "W", "T", "F", "S"]
                        delegate: Text { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; color: Theme.fgMuted; font.family: Theme.fontFamily; font.pixelSize: Theme.sz(8); font.weight: Font.Bold }
                    }
                    Repeater {
                        model: root.days
                        delegate: Item {
                            required property int modelData
                            readonly property bool isToday: root.isCur && modelData === root.todayDate.getDate()
                            readonly property bool isPicked: modelData > 0 && modelData === root.selDay
                            Layout.fillWidth: true; Layout.preferredHeight: Theme.px(22)
                            Rectangle {
                                anchors.centerIn: parent; width: Theme.px(21); height: Theme.px(21); radius: Theme.px(10.5)
                                color: parent.isToday ? Theme.primary : (parent.isPicked ? Theme.hoverBg : "transparent")
                                Behavior on color { ColorAnimation { duration: Hub.animFast } }
                                Text { anchors.centerIn: parent; visible: modelData > 0; text: modelData; color: parent.parent.isToday ? Theme.primaryText : (parent.parent.isPicked ? Theme.fg : Theme.fgDim); font.family: Theme.fontFamily; font.pixelSize: Theme.sz(9); font.weight: (parent.parent.isToday || parent.parent.isPicked) ? Font.Bold : Font.Normal }
                            }
                            MouseArea {
                                anchors.fill: parent
                                enabled: modelData > 0
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selDay = (root.selDay === modelData ? -1 : modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
