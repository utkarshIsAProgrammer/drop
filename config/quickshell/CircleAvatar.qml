import QtQuick

// CircleAvatar — crisp, anti-aliased circular image (still or GIF) with a letter fallback.
Item {
    id: root

    property string src: ""
    property bool animated: false
    property color bgColor: Theme.primary
    property color fgColor: Theme.primaryText
    property string initial: ""

    readonly property bool hasImage: root.src !== ""
    readonly property bool imageReady: root.animated ? (animImg.status === AnimatedImage.Ready)
                                                     : (stillImg.status === Image.Ready)

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: root.bgColor
        visible: !media.visible
        Text {
            anchors.centerIn: parent
            text: root.initial
            color: root.fgColor
            font.family: Theme.fontFamily
            font.pixelSize: Math.max(8, Math.round(root.height * 0.42))
            font.weight: Font.Bold
        }
    }

    Item {
        id: media
        anchors.fill: parent
        visible: root.hasImage && root.imageReady

        Image {
            id: stillImg
            anchors.fill: parent
            visible: false
            source: root.hasImage && !root.animated ? root.src : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(Math.max(96, Math.round(root.width * 3)), Math.max(96, Math.round(root.height * 3)))
            smooth: true
            mipmap: true
            asynchronous: false
        }
        AnimatedImage {
            id: animImg
            anchors.fill: parent
            visible: false
            source: root.animated ? root.src : ""
            fillMode: Image.PreserveAspectCrop
            smooth: true
            paused: !media.visible
        }

        ShaderEffect {
            anchors.fill: parent
            property variant sourceTex: root.animated ? animImg : stillImg
            property real edge: 2.0 / Math.max(8, root.width)
            fragmentShader: "CircleMask.frag.qsb"
        }
    }
}
