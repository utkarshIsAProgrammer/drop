import QtQuick 2.15

Item {
    id: btn

    signal clicked()

    property string icon: ""
    property string iconSource: ""
    property string tooltip: ""
    property color hoverColor: "#f0dfd8"
    property color baseColor: "#e6100a08"
    property color textColor: "#f0dfd8"
    property color mutedColor: "#d7c2b9"
    property bool enabled: true

    width: 46; height: 46

    Rectangle {
        id: circle
        anchors.centerIn: parent
        width: area.containsMouse ? 46 : 42
        height: width
        radius: width / 2
        color: area.containsMouse ? "#26ffffff" : "#14000000"
        border.color: area.containsMouse ? btn.hoverColor : "#40ffffff"
        border.width: 1
        opacity: btn.enabled ? 1.0 : 0.35

        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 140 } }

        Image {
            visible: btn.iconSource.length > 0
            anchors.centerIn: parent
            width: 20; height: 20
            source: btn.iconSource
            fillMode: Image.PreserveAspectFit
            sourceSize.width: 40
            sourceSize.height: 40
        }

        Text {
            visible: btn.iconSource.length === 0
            anchors.centerIn: parent
            font.pixelSize: area.containsMouse ? 18 : 16
            color: area.containsMouse ? btn.hoverColor : btn.mutedColor
            text: btn.icon
            Behavior on font.pixelSize { NumberAnimation { duration: 140 } }
        }
    }

    // Tooltip label above the button
    Rectangle {
        id: tip
        visible: area.containsMouse && btn.tooltip.length > 0
        opacity: visible ? 1 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top
        anchors.bottomMargin: 10
        width: tipText.width + 20
        height: 26
        radius: 13
        color: btn.baseColor
        border.color: "#33ffffff"
        border.width: 1

        Text {
            id: tipText
            anchors.centerIn: parent
            text: btn.tooltip
            color: btn.textColor
            font { family: "Adwaita Sans"; pixelSize: 11; weight: Font.Medium }
        }

        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: btn.enabled
        cursorShape: btn.enabled && containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
