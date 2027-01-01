import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Pam

// Velvet lock screen surface — blurred wallpaper, big clock, animated avatar and PAM unlock.
Item {
    id: root

    // Set by the host shell: the WlSessionLock released on success
    property var lockTarget: null
    property bool preview: false          // true when shown in a normal preview window

    property string pendingPwd: ""
    property string errorMsg: ""
    property bool busy: false
    readonly property string userName: Hub.userName

    property string timeText: "00:00"
    property string dateText: ""

    signal unlocked()

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            const d = new Date();
            root.timeText = String(d.getHours()).padStart(2, "0") + ":" + String(d.getMinutes()).padStart(2, "0");
            const days = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];
            const months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
            root.dateText = days[d.getDay()] + ", " + String(d.getDate()).padStart(2, "0") + " " + months[d.getMonth()];
        }
    }

    // ── Backdrop: current wallpaper, blurred and dimmed ──
    Rectangle { anchors.fill: parent; color: Theme.bgBase }

    Image {
        id: wall
        anchors.fill: parent
        source: "file://" + (Quickshell.env("HOME") || "") + "/.local/state/velvet-wall-current"
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        visible: wall.status === Image.Ready
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: 0.92
    }
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(Theme.bgBase.r, Theme.bgBase.g, Theme.bgBase.b, 0.56)
    }

    // ── Centre stack ──
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -Theme.px(10)
        spacing: Theme.px(16)

        CircleAvatar {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(132); height: Theme.px(132)
            src: Hub.profilePic !== "" ? "file://" + Hub.profilePic : ""
            animated: Hub.profileAnimated
            bgColor: Hub.avatarBg()
            fgColor: Hub.avatarFg()
            initial: (Hub.userName || "U").slice(0, 1).toUpperCase()
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.timeText
            color: Theme.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.px(86)
            font.weight: Font.DemiBold
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.25)
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.dateText
            color: Theme.fgMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.px(15)
        }

        Item { width: 1; height: Theme.px(18) }

        // Password field
        Rectangle {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.px(248); height: Theme.px(44)
            radius: height / 2
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.86)
            border.width: 1.5
            border.color: lockInput.activeFocus ? Theme.primary : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.16)
            Behavior on border.color { ColorAnimation { duration: 150 } }

            Text {
                anchors.centerIn: parent
                visible: lockInput.text.length === 0
                text: root.busy ? "unlocking…" : "unlock"
                color: Theme.fgMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.px(11)
                font.letterSpacing: 0.6
            }

            TextInput {
                id: lockInput
                anchors.fill: parent
                anchors.leftMargin: Theme.px(24); anchors.rightMargin: Theme.px(24)
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                echoMode: TextInput.Password
                passwordCharacter: "●"
                passwordMaskDelay: 0
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.px(13)
                selectionColor: Theme.primary
                selectedTextColor: Theme.primaryText
                clip: true
                focus: !root.preview
                onTextChanged: { if (root.errorMsg !== "" && text.length > 0) root.errorMsg = ""; }
                onAccepted: root.submit()
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.errorMsg !== ""
            text: root.errorMsg
            color: Theme.error
            font.family: Theme.fontFamily
            font.pixelSize: Theme.px(10)
            font.weight: Font.DemiBold
        }
    }

    // ── Bottom status ──
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theme.px(34)
        visible: Hub.hasBat
        text: Hub.batLabel
        color: Theme.fgMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.px(11)
    }

    // ── PAM ──
    PamContext {
        id: pam
        config: "login"
        user: root.userName

        onPamMessage: {
            if (responseRequired) respond(root.pendingPwd);
        }
        onCompleted: result => {
            root.busy = false;
            if (result === PamResult.Success) {
                root.pendingPwd = "";
                lockInput.text = "";
                if (root.lockTarget) root.lockTarget.locked = false;
                root.unlocked();
            } else {
                root.pendingPwd = "";
                lockInput.text = "";
                root.errorMsg = result === PamResult.MaxTries ? "Too many attempts" : "Incorrect password";
                lockInput.forceActiveFocus();
            }
        }
        onError: error => {
            root.busy = false;
            root.pendingPwd = "";
            root.errorMsg = "Authentication error";
            lockInput.forceActiveFocus();
        }
    }

    function submit() {
        if (root.busy) return;
        const pwd = lockInput.text;
        if (pwd.length === 0) return;
        root.errorMsg = "";
        root.pendingPwd = pwd;
        root.busy = true;
        lockInput.text = "";
        if (!pam.start()) {
            root.busy = false;
            root.pendingPwd = "";
            root.errorMsg = "Could not start authentication";
        }
    }

    function focusInput() {
        Qt.callLater(() => lockInput.forceActiveFocus());
    }

    Component.onCompleted: focusInput()
    onVisibleChanged: if (visible) focusInput()
}
