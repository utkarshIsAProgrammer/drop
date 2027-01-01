import QtQuick 2.15
import SddmComponents 2.0
import "components"

Item {
    id: root
    anchors.fill: parent

    // ── State ────────────────────────────────────
    property int authState: 0          // 0=idle, 1=authenticating, 2=success, 3=failed
    property bool showLoginBar: false
    property string selectedUser: ""
    property string selectedRealName: ""

    readonly property bool demoMode: !userModel || userModel.count === 0
    readonly property string sessionLabel: {
        if (!sessionModel || sessionModel.lastIndex < 0) return ""
        try {
            var s = sessionModel.get(sessionModel.lastIndex)
            if (s && s.name) return s.name
        } catch (e) {}
        return ""
    }
    readonly property string hostLabel: (typeof sddm !== "undefined" && sddm.hostName) ? sddm.hostName : ""

    // ── Theme config ([General] from theme.conf) ─
    readonly property string wallpPath:  config.wallpaper ? config.wallpaper : ""
    readonly property string profileImg: config.profileImage ? config.profileImage : ""
    readonly property string avatarCol:  config.avatarColor ? config.avatarColor : ""
    readonly property string accentCol:  config.accent ? config.accent : "#ffb68f"
    readonly property string baseTint:   config.backgroundTint ? config.backgroundTint : "#140c09"
    readonly property string orbACol:    config.orbAccent1 ? config.orbAccent1 : accentCol
    readonly property string orbBCol:    config.orbAccent2 ? config.orbAccent2 : accentCol
    readonly property string orbCCol:    config.orbAccent3 ? config.orbAccent3 : accentCol
    readonly property string txtPrimary: config.normalText ? config.normalText : "#f0dfd8"
    readonly property string txtMuted:   config.mutedText ? config.mutedText : "#d7c2b9"
    readonly property string txtPlaceholder: config.placeholderText ? config.placeholderText : "#a09085"
    readonly property string successCol: config.successText ? config.successText : "#4ade80"
    readonly property string failCol:    config.failureText ? config.failureText : "#f87171"
    readonly property string rebootCol:  config.rebootColor ? config.rebootColor : "#fb923c"
    readonly property string pwrCol:     config.powerColor ? config.powerColor : "#ef4444"
    readonly property int    panelR:     config.panelRadius ? parseInt(config.panelRadius) : 20

    // ── Helpers ──────────────────────────────────
    function withAlpha(hex, a) {
        // Accept #rrggbb and return #aarrggbb for QML colors
        var h = hex.replace("#", "")
        if (h.length !== 6) return hex
        var aa = Math.max(0, Math.min(255, Math.round(a * 255))).toString(16)
        if (aa.length < 2) aa = "0" + aa
        return "#" + aa + h
    }

    function initialColor(name) {
        if (avatarCol.length > 0) return avatarCol
        var cols = ["#ffb68f", "#a78bfa", "#60a5fa", "#34d399", "#f472b6", "#22d3ee", "#fb923c", "#e879f9"]
        var sum = 0
        for (var i = 0; i < name.length; i++) sum += name.charCodeAt(i)
        return cols[sum % cols.length]
    }

    function submitLogin() {
        if (root.selectedUser.length === 0 || pwInput.text.length === 0) return
        root.authState = 1
        var idx = (typeof sessionModel !== "undefined" && sessionModel.lastIndex >= 0)
                  ? sessionModel.lastIndex : 0
        sddm.login(root.selectedUser, pwInput.text, idx)
    }

    // ── LAYER 0: Solid base (velvet bg tint) ─────
    Rectangle { anchors.fill: parent; color: root.baseTint }

    // ── LAYER 1: Wallpaper, blurred (Qt6 MultiEffect) ──
    Item {
        id: wallpaperContainer
        anchors.fill: parent

        // Cheap, robust blur: decouple decode size from screen size so the
        // upscaled image is smoothly interpolated (Qt5-compatible, no effects module).
        Image {
            id: wallpaperEffect
            anchors.fill: parent
            source: root.wallpPath
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            smooth: true
            cache: false
            sourceSize.width: 96
            sourceSize.height: 54
            opacity: 0

            onStatusChanged: {
                if (status === Image.Ready) wfFadeIn.start()
            }
        }

        OpacityAnimator {
            id: wfFadeIn
            target: wallpaperEffect
            from: 0; to: 1.0
            duration: 800
        }

        // Vignette darkening (bottom fade, native rectangle gradient)
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.35; color: "transparent" }
                GradientStop { position: 1.0; color: "#99000000" }
            }
        }

        // Radial vignette (generated PNG)
        Image {
            anchors.fill: parent
            source: "orbs/vignette.png"
            fillMode: Image.Stretch
            opacity: 0.9
        }
    }

    // ── LAYER 2: Animated gradient mesh orbs ─────
    Item {
        anchors.fill: parent
        z: 1

        // Orb A — warm primary accent
        Item {
            width: Math.max(root.width, root.height) * 0.52
            height: width
            x: -root.width * 0.15
            y: root.height * 0.10

            Image {
                anchors.fill: parent
                source: "orbs/orb_a.png"
                fillMode: Image.Stretch
                opacity: 0.9
            }

            NumberAnimation on x {
                running: root.authState < 2
                loops: Animation.Infinite
                from: -root.width * 0.15; to: root.width * 0.55
                duration: 45000; easing.type: Easing.InOutSine
            }
            NumberAnimation on y {
                running: root.authState < 2
                loops: Animation.Infinite
                from: root.height * 0.10; to: root.height * 0.55
                duration: 38000; easing.type: Easing.InOutSine
            }
        }

        // Orb B — complementary secondary
        Item {
            width: Math.max(root.width, root.height) * 0.44
            height: width
            x: root.width * 0.30
            y: root.height * 0.35

            Image {
                anchors.fill: parent
                source: "orbs/orb_b.png"
                fillMode: Image.Stretch
                opacity: 0.8
            }

            NumberAnimation on x {
                running: root.authState < 2
                loops: Animation.Infinite
                from: root.width * 0.30; to: root.width * 0.82
                duration: 50000; easing.type: Easing.InOutSine
            }
            NumberAnimation on y {
                running: root.authState < 2
                loops: Animation.Infinite
                from: root.height * 0.35; to: root.height * 0.08
                duration: 42000; easing.type: Easing.InOutSine
            }
        }

        // Orb C — cool tertiary
        Item {
            width: Math.max(root.width, root.height) * 0.38
            height: width
            x: root.width * 0.55
            y: root.height * 0.65

            Image {
                anchors.fill: parent
                source: "orbs/orb_c.png"
                fillMode: Image.Stretch
                opacity: 0.7
            }

            NumberAnimation on x {
                running: root.authState < 2
                loops: Animation.Infinite
                from: root.width * 0.55; to: root.width * 0.15
                duration: 55000; easing.type: Easing.InOutSine
            }
            NumberAnimation on y {
                running: root.authState < 2
                loops: Animation.Infinite
                from: root.height * 0.65; to: root.height * 0.25
                duration: 48000; easing.type: Easing.InOutSine
            }
        }
    }

    // ── LAYER 3: Content ─────────────────────────
    Item {
        anchors.fill: parent
        z: 10

        // Clock & date (top center)
        Column {
            anchors.top: parent.top
            anchors.topMargin: 44
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Text {
                id: clockLbl
                font { family: "Adwaita Sans"; pixelSize: 76; weight: Font.Thin }
                color: root.txtPrimary
                opacity: 0.9
                text: "00:00"

                function updTime() {
                    var d = new Date()
                    text = d.getHours().toString().padStart(2, "0") + ":" +
                           d.getMinutes().toString().padStart(2, "0")
                }

                Component.onCompleted: updTime()

                Timer {
                    interval: 1000; running: true; repeat: true
                    onTriggered: clockLbl.updTime()
                }
            }

            Text {
                id: dateLbl
                font { family: "Adwaita Sans"; pixelSize: 16; weight: Font.Light }
                color: root.txtMuted
                opacity: 0.55
                text: ""

                function updDate() {
                    var d = new Date()
                    var m = ["January","February","March","April","May","June","July",
                             "August","September","October","November","December"]
                    var w = ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
                    text = w[d.getDay()] + ", " + m[d.getMonth()] + " " + d.getDate()
                }

                Component.onCompleted: updDate()

                Timer {
                    interval: 60000; running: true; repeat: true
                    onTriggered: dateLbl.updDate()
                }
            }
        }

        // User avatar row (center)
        Row {
            id: avatarRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: -40
            spacing: 28

            Repeater {
                model: root.demoMode ? [{ name: "preview", realName: "Preview User", icon: "" }] : userModel

                Item {
                    id: avatarDelegate
                    width: 108; height: 112

                    readonly property bool isSelected: root.selectedUser === model.name || (root.demoMode && root.selectedUser === "")
                    readonly property string displayName: (model.realName && model.realName.length > 0) ? model.realName : model.name
                    // Custom (pre-masked circular) profile picture only; fall back to initials
                    // instead of the system avatar so no square box can appear.
                    readonly property string imgSource: root.profileImg.length > 0 ? root.profileImg : ""
                    readonly property bool isGif: imgSource.toLowerCase().indexOf(".gif") >= 0

                    // Selected glow behind circle
                    Rectangle {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -16
                        width: 92; height: 92; radius: width / 2
                        color: root.accentCol
                        visible: avatarDelegate.isSelected
                        opacity: 0.0
                        SequentialAnimation on opacity {
                            running: avatarDelegate.isSelected
                            loops: Animation.Infinite
                            NumberAnimation { from: 0.06; to: 0.24; duration: 1800; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.24; to: 0.06; duration: 1800; easing.type: Easing.InOutSine }
                        }
                    }

                    // Circular clipped avatar (no box behind the picture)
                    Rectangle {
                        id: avatarClip
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 0
                        width: 80; height: 80; radius: width / 2
                        clip: true
                        color: "transparent"

                        // Fallback gradient + initial (hidden once a picture loads)
                        Rectangle {
                            anchors.fill: parent
                            visible: !avatarPic.visible && !avatarGif.visible
                            gradient: Gradient {
                                GradientStop { position: 0; color: initialColor(model.name) }
                                GradientStop { position: 1; color: withAlpha(initialColor(model.name), 0.65) }
                            }
                            Text {
                                anchors.centerIn: parent
                                font { family: "Adwaita Sans"; pixelSize: 28; weight: Font.Medium }
                                color: "#b3000000"
                                text: model.name.length > 0 ? model.name.charAt(0).toUpperCase() : "?"
                            }
                        }

                        Image {
                            id: avatarPic
                            anchors.fill: parent
                            source: avatarDelegate.imgSource
                            visible: !avatarDelegate.isGif && source != "" && status === Image.Ready
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            smooth: true
                            sourceSize.width: 240
                            sourceSize.height: 240
                        }

                        AnimatedImage {
                            id: avatarGif
                            anchors.fill: parent
                            source: avatarDelegate.isGif ? avatarDelegate.imgSource : ""
                            visible: avatarDelegate.isGif && status === AnimatedImage.Ready
                            fillMode: Image.PreserveAspectFit
                            playing: visible
                        }
                    }

                    // Ring on top of the clipped picture
                    Rectangle {
                        anchors.fill: avatarClip
                        radius: width / 2
                        color: "transparent"
                        border.width: avatarDelegate.isSelected ? 3 : 2
                        border.color: avatarDelegate.isSelected ? root.accentCol : "#40ffffff"
                    }

                    // Display name under avatar
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: avatarClip.y + avatarClip.height + 10
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: avatarDelegate.displayName
                        font { family: "Adwaita Sans"; pixelSize: 13; weight: Font.Medium }
                        color: root.txtPrimary
                        opacity: avatarDelegate.isSelected ? 0.0 : 0.45
                        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: {
                            root.selectedUser = model.name
                            root.selectedRealName = avatarDelegate.displayName
                            root.showLoginBar = true
                            pwInput.forceActiveFocus()
                        }
                    }

                    Component.onCompleted: {
                        // Prefer the last user; otherwise preselect the first user
                        if (root.selectedUser === "" && !root.demoMode) {
                            if (userModel && userModel.lastUser && model.name === userModel.lastUser) {
                                root.selectedUser = model.name
                                root.selectedRealName = avatarDelegate.displayName
                                root.showLoginBar = true
                            } else if (index === 0) {
                                root.selectedUser = model.name
                                root.selectedRealName = avatarDelegate.displayName
                                root.showLoginBar = true
                            }
                        }
                    }
                }
            }
        }

        // Selected user info (real name + username / session / host)
        Column {
            id: selectedInfo
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: avatarRow.bottom
            anchors.topMargin: 14
            spacing: 4

            // Only show the display name when it adds something over the username label
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.selectedRealName.length > 0 && root.selectedRealName.trim().toLowerCase() !== root.selectedUser.trim().toLowerCase()
                text: root.selectedRealName
                font { family: "Adwaita Sans"; pixelSize: 19; weight: Font.Medium }
                color: root.txtPrimary
                opacity: 0.95
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: {
                    var parts = []
                    if (root.selectedUser.length > 0) parts.push("@" + root.selectedUser)
                    if (root.sessionLabel.length > 0) parts.push(root.sessionLabel)
                    if (root.hostLabel.length > 0) parts.push(root.hostLabel)
                    return parts.join("  ·  ")
                }
                font { family: "Adwaita Sans"; pixelSize: 14; weight: Font.Normal }
                color: root.txtMuted
                opacity: 0.65
            }
        }

        // Frosted-glass password bar
        Rectangle {
            id: loginBar
            anchors.horizontalCenter: parent.horizontalCenter
            y: selectedInfo.y + selectedInfo.height + 20
            width: Math.min(parent.width * 0.8, 420)
            height: 52
            radius: root.panelR
            color: root.withAlpha(root.baseTint, 0.86)

            visible: root.showLoginBar || opacity > 0
            opacity: root.showLoginBar ? 1.0 : 0.0

            Behavior on opacity { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

            // Top highlight
            Rectangle {
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: 1
                gradient: Gradient {
                    GradientStop { position: 0; color: "#1affffff" }
                    GradientStop { position: 1; color: "#05ffffff" }
                }
            }

            clip: true

            // Placeholder label (plain TextInput has no placeholder property)
            Text {
                anchors.left: pwInput.left
                anchors.right: pwInput.right
                anchors.verticalCenter: pwInput.verticalCenter
                verticalAlignment: Text.AlignVCenter
                text: "Password"
                color: root.txtPlaceholder
                font { family: "Adwaita Sans"; pixelSize: 15; weight: Font.Normal }
                visible: pwInput.text.length === 0
            }

            TextInput {
                id: pwInput
                anchors.left: parent.left
                anchors.leftMargin: 24
                anchors.right: submitBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                height: parent.height
                verticalAlignment: TextInput.AlignVCenter
                font { family: "Adwaita Sans"; pixelSize: 15; weight: Font.Normal }
                color: root.txtPrimary
                echoMode: TextInput.Password
                selectByMouse: true
                selectionColor: root.accentCol
                clip: true

                onAccepted: root.submitLogin()
            }

            // Submit button (smooth circular accent button with send icon)
            Item {
                id: submitBtn
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 6
                width: 42; height: 42

                Rectangle {
                    id: submitCircle
                    anchors.centerIn: parent
                    width: submitArea.containsMouse ? 40 : 38
                    height: width
                    radius: width / 2
                    color: root.accentCol
                    scale: submitArea.pressed ? 0.94 : 1.0

                    Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 90 } }

                    // soft inner highlight
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.color: "#33ffffff"
                        border.width: 1
                    }

                    Image {
                        anchors.centerIn: parent
                        width: 17; height: 17
                        source: "assets/send.svg"
                        fillMode: Image.PreserveAspectFit
                        sourceSize.width: 34
                        sourceSize.height: 34
                    }
                }

                MouseArea {
                    id: submitArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: containsMouse ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.submitLogin()
                }
            }
        }

        // Status / error toast
        Text {
            id: toast
            anchors.horizontalCenter: parent.horizontalCenter
            y: loginBar.y + loginBar.height + 18
            width: 280
            font { family: "Adwaita Sans"; pixelSize: 12; weight: Font.Normal }
            color: root.authState === 3 ? root.failCol : root.txtMuted
            opacity: 0.0
            visible: opacity > 0
            elide: Text.ElideMiddle
            maximumLineCount: 1
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        // Loading spinner (three pulsing dots)
        Row {
            anchors.centerIn: parent
            spacing: 8
            visible: root.authState === 1
            opacity: root.authState === 1 ? 1.0 : 0.0

            Rectangle { width: 6; height: 6; radius: 3; color: root.accentCol
                SequentialAnimation on opacity { loops: Animation.Infinite
                    NumberAnimation { from: 0.2; to: 1.0; duration: 500; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: 350 } } }
            Rectangle { width: 6; height: 6; radius: 3; color: root.accentCol
                SequentialAnimation on opacity { loops: Animation.Infinite
                    PauseAnimation { duration: 180 }
                    NumberAnimation { from: 0.2; to: 1.0; duration: 500; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: 350 } } }
            Rectangle { width: 6; height: 6; radius: 3; color: root.accentCol
                SequentialAnimation on opacity { loops: Animation.Infinite
                    PauseAnimation { duration: 360 }
                    NumberAnimation { from: 0.2; to: 1.0; duration: 500; easing.type: Easing.InOutSine }
                    PauseAnimation { duration: 350 } } }
        }

        // Power buttons (bottom-right)
        Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 36
            anchors.rightMargin: 28
            spacing: 14

            IconButton {
                iconSource: Qt.resolvedUrl("assets/suspend.svg")
                tooltip: (typeof sddm !== "undefined" && sddm.canSuspend) ? "Sleep" : "Sleep (unavailable)"
                enabled: (typeof sddm !== "undefined" && sddm.canSuspend)
                hoverColor: root.txtPrimary
                baseColor: root.withAlpha(root.baseTint, 0.90)
                textColor: root.txtPrimary
                mutedColor: root.txtMuted
                onClicked: { try { sddm.suspend() } catch (e) { console.log("[Zephyr]", e) } }
            }

            IconButton {
                iconSource: Qt.resolvedUrl("assets/reboot.svg")
                tooltip: (typeof sddm !== "undefined" && sddm.canReboot) ? "Reboot" : "Reboot (unavailable)"
                enabled: (typeof sddm !== "undefined" && sddm.canReboot)
                hoverColor: root.rebootCol
                baseColor: root.withAlpha(root.baseTint, 0.90)
                textColor: root.txtPrimary
                mutedColor: root.txtMuted
                onClicked: { try { sddm.reboot() } catch (e) { console.log("[Zephyr]", e) } }
            }

            IconButton {
                iconSource: Qt.resolvedUrl("assets/power.svg")
                tooltip: (typeof sddm !== "undefined" && sddm.canPowerOff) ? "Shut down" : "Shut down (unavailable)"
                enabled: (typeof sddm !== "undefined" && sddm.canPowerOff)
                hoverColor: root.pwrCol
                baseColor: root.withAlpha(root.baseTint, 0.90)
                textColor: root.txtPrimary
                mutedColor: root.txtMuted
                onClicked: { try { sddm.powerOff() } catch (e) { console.log("[Zephyr]", e) } }
            }
        }
    }

    // ── Success expanding circle ─────────────────
    Rectangle {
        id: successOverlay
        anchors.centerIn: parent
        width: root.authState === 2 ? Math.max(root.width, root.height) : 0
        height: width
        radius: width / 2
        color: root.successCol
        visible: root.authState === 2

        Behavior on width { NumberAnimation { duration: 1100; easing.type: Easing.InQuad } }
    }

    // ── Error shake ──────────────────────────────
    RotationAnimation {
        target: avatarRow
        properties: "rotation"
        from: -2; to: 2
        duration: 35
        loops: 8
        running: root.authState === 3
    }

    // ── Red flash on failed login ────────────────
    Rectangle {
        anchors.fill: parent
        color: root.failCol
        opacity: 0.0
        visible: root.authState === 3

        SequentialAnimation on opacity {
            running: root.authState === 3
            PauseAnimation { duration: 80 }
            NumberAnimation { from: 0.25; to: 0.0; duration: 500; easing.type: Easing.OutQuad }
        }
    }

    // ── Timers ───────────────────────────────────
    Timer { id: successTimer; running: false; repeat: false; onTriggered: Qt.quit() }

    Timer {
        id: errorResetTimer
        running: false; repeat: false; interval: 2800
        onTriggered: {
            root.authState = 0
            pwInput.text = ""
            toast.opacity = 0
        }
    }

    // ── SDDM signals ─────────────────────────────
    Connections {
        target: sddm

        function onLoginSucceeded() {
            root.authState = 2
            successTimer.interval = 2200
            successTimer.start()
        }

        function onLoginFailed(message) {
            root.authState = 3
            toast.text = (message && message.length) ? message : "Authentication failed"
            toast.opacity = 0.9
            errorResetTimer.start()
        }

        function onInformationMessage(message) {
            toast.text = message
            toast.opacity = 0.9
        }
    }

    Component.onCompleted: {
        if (root.demoMode) {
            root.selectedUser = "preview"
            root.selectedRealName = "Preview User"
            root.showLoginBar = true
        }
        // Auto-focus password if a default user exists
        if (root.selectedUser.length > 0) pwInput.forceActiveFocus()
    }
}
