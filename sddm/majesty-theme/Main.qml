/*
    Majesty SDDM theme: the lockscreen's Majesty login (red ring avatar,
    letter-spaced Poppins, underline password field, ACCESS DENIED flash)
    over the Majesty screensaver background (GPU digit rain + red sparks).
*/

import QtQuick
import QtQuick.Effects
import QtQuick.Particles
import QtQuick.Controls as QQC2

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#000000"

    readonly property color red: "#ff2d2d"
    readonly property color softRed: "#ff5a5a"
    readonly property color paleRed: "#ff7a7a"
    readonly property var en: Qt.locale("en_US")

    FontLoader { id: poppins; source: "fonts/Poppins.ttf" }
    FontLoader { id: anurati; source: "fonts/Anurati.otf" }
    readonly property string font: poppins.name

    // ── state ──
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : plasmaSessionIndex()
    function plasmaSessionIndex() {
        for (var i = 0; i < sessionModel.rowCount(); ++i) {
            var n = String(sessionModel.data(sessionModel.index(i, 0), 260)).toLowerCase()
            if (n.indexOf("plasma") >= 0 && n.indexOf("x11") < 0) return i
        }
        return 0
    }
    readonly property int userCount: userModel.rowCount()
    readonly property int sessionCount: sessionModel.rowCount()
    function userData(role) { return userModel.data(userModel.index(userIndex, 0), role) }
    readonly property string userName: userData(257) || ""
    readonly property string userRealName: userData(258) || ""
    readonly property string userIcon: userData(260) || ""
    readonly property string sessionName: sessionModel.data(sessionModel.index(sessionIndex, 0), 260) || ""
    property bool busy: false
    property real denied: 0
    property bool capsLock: keyboard ? keyboard.capsLock : false
    property date now: new Date()
    property bool saver: false
    readonly property int saverTimeout: Number(config.screensaverTimeout !== undefined ? config.screensaverTimeout : 600)

    // reset the idle timer; leaves the screensaver and focuses the password field
    function poke() {
        idleTimer.restart()
        if (saver) {
            saver = false
            passwordBox.forceActiveFocus()
        }
    }
    Timer {
        id: idleTimer
        interval: Math.max(5, root.saverTimeout) * 1000
        running: root.saverTimeout > 0 && !root.busy
        onTriggered: {
            root.saver = true
            saverKeys.forceActiveFocus()
        }
    }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.now = new Date()
    }

    function login() {
        if (busy) return
        busy = true
        sddm.login(userName, passwordBox.text, sessionIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            passwordBox.text = ""
            passwordBox.forceActiveFocus()
            deniedAnim.restart()
        }
        function onLoginSucceeded() {
            fadeOut.start()
        }
    }
    SequentialAnimation {
        id: deniedAnim
        NumberAnimation { target: root; property: "denied"; to: 1; duration: 90 }
        PauseAnimation { duration: 1800 }
        NumberAnimation { target: root; property: "denied"; to: 0; duration: 600 }
    }

    // ───────────── background (same as the Majesty screensaver) ─────────────
    Item {
        id: scene
        anchors.fill: parent

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#000000" }
                GradientStop { position: 0.55; color: "#0d0101" }
                GradientStop { position: 1.0; color: "#1a0202" }
            }
        }

        ShaderEffect {
            id: rain
            anchors.fill: parent
            property real time: 0
            property size res: Qt.size(width, height)
            property variant atlas: Image { source: "images/digits.png"; smooth: true; mipmap: true }
            fragmentShader: "shaders/rain.frag.qsb"
            blending: true
            FrameAnimation {
                running: true
                onTriggered: rain.time += frameTime
            }
        }

        ParticleSystem { id: sparks }
        Emitter {
            system: sparks
            group: "dot"
            anchors.fill: parent
            emitRate: scene.width * scene.height / 26000 / 14
            lifeSpan: 14000; lifeSpanVariation: 4000
            size: 5; sizeVariation: 3
            velocity: AngleDirection { angle: 270; angleVariation: 25; magnitude: 14; magnitudeVariation: 10 }
        }
        Emitter {
            system: sparks
            group: "glow"
            anchors.fill: parent
            emitRate: scene.width * scene.height / 26000 / 14 / 4
            lifeSpan: 14000; lifeSpanVariation: 4000
            size: 26; sizeVariation: 8
            velocity: AngleDirection { angle: 270; angleVariation: 20; magnitude: 12; magnitudeVariation: 8 }
        }
        ImageParticle {
            system: sparks
            groups: ["dot"]
            source: "qrc:///particleresources/glowdot.png"
            color: "#ff3c32"; colorVariation: 0.05
            alpha: 0.85; alphaVariation: 0.4
            entryEffect: ImageParticle.Fade
        }
        ImageParticle {
            system: sparks
            groups: ["glow"]
            source: "qrc:///particleresources/glowdot.png"
            color: "#ff2d2d"
            alpha: 0.14; alphaVariation: 0.06
            entryEffect: ImageParticle.Fade
        }

        // darken the middle so the login stays readable
        Rectangle {
            anchors.centerIn: parent
            width: 700; height: parent.height
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#00000000" }
                GradientStop { position: 0.35; color: "#50000000" }
                GradientStop { position: 0.65; color: "#50000000" }
                GradientStop { position: 1.0; color: "#00000000" }
            }
        }
        Rectangle {   // vignette
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#c0000000" }
                GradientStop { position: 0.12; color: "#00000000" }
                GradientStop { position: 0.88; color: "#00000000" }
                GradientStop { position: 1.0; color: "#c0000000" }
            }
        }
    }

    // ───────────── login UI (hidden while the screensaver runs) ─────────────
    Item {
        id: loginUi
        anchors.fill: parent
        opacity: root.saver ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }

        // ───────────── clock (like the lockscreen's MajestyClock) ─────────────
        Column {
            id: clock
            anchors.top: parent.top
            anchors.topMargin: parent.height * 0.09
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.en.toString(root.now, "dddd").toUpperCase()
                font.family: anurati.name
                font.pixelSize: 110
                font.letterSpacing: 30
                color: root.red
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.en.toString(root.now, "dd MMM yyyy").toUpperCase()
                font.family: root.font
                font.pixelSize: 24
                font.letterSpacing: 6
                color: root.softRed
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "- " + Qt.formatTime(root.now, "HH:mm:ss") + " -"
                font.family: root.font
                font.pixelSize: 24
                font.letterSpacing: 6
                color: root.paleRed
            }
        }

        // ───────────── user header: avatar with red ring + spaced name ─────────────
        Column {
            id: userHeader
            anchors.bottom: parent.verticalCenter
            anchors.bottomMargin: -30
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18

            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 132; height: 132

                Rectangle {   // soft outer ring
                    anchors.centerIn: parent
                    width: 132; height: 132; radius: 66
                    color: "transparent"
                    border.color: root.red; border.width: 1
                    opacity: 0.25 + 0.5 * root.denied
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: 112; height: 112; radius: 56
                    color: "#140303"

                    Image {
                        id: avatar
                        anchors.fill: parent
                        source: root.userIcon ? (root.userIcon.indexOf("/") === 0 ? "file://" + root.userIcon : root.userIcon) : ""
                        sourceSize: Qt.size(224, 224)
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        visible: false
                    }
                    Rectangle {
                        id: avatarMask
                        anchors.fill: parent
                        radius: width / 2
                        layer.enabled: true
                        layer.smooth: true
                        visible: false
                    }
                    MultiEffect {
                        anchors.fill: parent
                        source: avatar
                        maskEnabled: true
                        maskSource: avatarMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                        visible: avatar.status === Image.Ready
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: avatar.status !== Image.Ready
                        text: (root.userRealName || root.userName || "?").charAt(0).toUpperCase()
                        color: root.red
                        font.family: root.font
                        font.pixelSize: 48
                    }
                }
                Rectangle {   // crisp inner ring
                    anchors.centerIn: parent
                    width: 116; height: 116; radius: 58
                    color: "transparent"
                    border.color: root.red; border.width: 2
                }
                MouseArea {   // click the avatar to switch user (only with several users)
                    anchors.fill: parent
                    enabled: root.userCount > 1
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.userIndex = (root.userIndex + 1) % root.userCount
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (root.userRealName || root.userName).toUpperCase()
                color: root.softRed
                font.family: root.font
                font.pixelSize: 26
                font.letterSpacing: 10
            }
        }

        // ───────────── password ─────────────
        Item {
            id: passwordLayout
            anchors.top: userHeader.bottom
            anchors.topMargin: 32
            anchors.horizontalCenter: parent.horizontalCenter
            width: 360
            height: 64

            Text {
                anchors.left: parent.left
                anchors.top: parent.top
                text: root.denied > 0.01 ? "ACCESS DENIED" : (root.busy ? "AUTHENTICATING" : "PASSWORT")
                color: root.denied > 0.01 ? root.red : root.paleRed
                opacity: root.denied > 0.01 ? 1 : (passwordBox.activeFocus || passwordBox.text.length ? 0.9 : 0.6)
                font.family: root.font
                font.pixelSize: 12
                font.letterSpacing: 5
                font.bold: root.denied > 0.01
            }
            Text {
                anchors.right: parent.right
                anchors.top: parent.top
                visible: root.capsLock
                text: "CAPS LOCK"
                color: root.red
                font.family: root.font
                font.pixelSize: 10
                font.letterSpacing: 3
            }

            QQC2.TextField {
                id: passwordBox
                property bool showPassword: false
                anchors.left: parent.left
                anchors.right: loginButton.left
                anchors.rightMargin: 8
                anchors.bottom: underline.top
                anchors.bottomMargin: 2
                height: 34
                leftPadding: 0; topPadding: 0; bottomPadding: 0
                rightPadding: text.length > 0 ? 52 : 0
                verticalAlignment: TextInput.AlignVCenter
                echoMode: showPassword ? TextInput.Normal : TextInput.Password
                passwordCharacter: "●"
                passwordMaskDelay: 0
                color: "#f2eeee"
                selectionColor: root.red
                selectedTextColor: "#ffffff"
                font.family: root.font
                font.pixelSize: showPassword ? 18 : 16
                font.letterSpacing: showPassword ? 3 : 7
                background: null
                focus: true
                enabled: !root.busy
                cursorVisible: activeFocus
                cursorDelegate: Rectangle {
                    width: 2; color: root.red
                    visible: passwordBox.cursorVisible
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: passwordBox.cursorVisible
                        NumberAnimation { to: 0; duration: 450 }
                        NumberAnimation { to: 1; duration: 450 }
                    }
                }
                onAccepted: root.login()
            onTextChanged: root.poke()
            Keys.onPressed: (event) => { root.poke(); event.accepted = false }
                Keys.onUpPressed: if (root.userCount > 1) root.userIndex = (root.userIndex + root.userCount - 1) % root.userCount
                Keys.onDownPressed: if (root.userCount > 1) root.userIndex = (root.userIndex + 1) % root.userCount
                Component.onCompleted: forceActiveFocus()
            }

            Text {   // show / hide toggle
                anchors.right: loginButton.left
                anchors.rightMargin: 10
                anchors.verticalCenter: passwordBox.verticalCenter
                visible: passwordBox.text.length > 0
                text: passwordBox.showPassword ? "HIDE" : "SHOW"
                color: root.paleRed
                opacity: eyeMa.containsMouse ? 1 : 0.55
                font.family: root.font
                font.pixelSize: 10
                font.letterSpacing: 3
                MouseArea {
                    id: eyeMa
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: passwordBox.showPassword = !passwordBox.showPassword
                }
            }

            QQC2.AbstractButton {
                id: loginButton
                anchors.right: parent.right
                anchors.verticalCenter: passwordBox.verticalCenter
                width: 34; height: 34
                hoverEnabled: true
                onClicked: root.login()
                contentItem: Text {
                    text: "→"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: loginButton.hovered || passwordBox.text.length ? root.red : root.paleRed
                    opacity: loginButton.hovered || passwordBox.text.length ? 1 : 0.5
                    font.family: root.font
                    font.pixelSize: 22
                }
                background: null
            }

            Rectangle {
                id: underline
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: root.red
                opacity: 0.35
            }
            Rectangle {   // lit part: grows when focused, full + bright on denied
                anchors.horizontalCenter: underline.horizontalCenter
                anchors.verticalCenter: underline.verticalCenter
                height: root.denied > 0.01 ? 3 : 2
                width: root.denied > 0.01 ? underline.width
                     : (passwordBox.text.length ? underline.width : (passwordBox.activeFocus ? underline.width * 0.35 : 0))
                color: root.denied > 0.01 ? "#ff4040" : root.red
                Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
            }
            Rectangle {   // glow under the line
                anchors.horizontalCenter: underline.horizontalCenter
                anchors.verticalCenter: underline.verticalCenter
                width: underline.width; height: 14; radius: 7
                color: root.red
                opacity: 0.18 * Math.max(root.denied, passwordBox.text.length ? 0.6 : 0)
            }
        }

        // ───────────── session + power ─────────────
        Row {
            anchors.top: passwordLayout.bottom
            anchors.topMargin: 40
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 44

            TextButton {
                fontFamily: root.font
                visible: sddm.canSuspend
                text: "Sleep"
                onClicked: sddm.suspend()
            }
            TextButton {
                fontFamily: root.font
                visible: sddm.canReboot
                text: "Restart"
                onClicked: sddm.reboot()
            }
            TextButton {
                fontFamily: root.font
                visible: sddm.canPowerOff
                text: "Shut down"
                onClicked: sddm.powerOff()
            }
        }

        TextButton {   // session: click to cycle
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 40
            anchors.horizontalCenter: parent.horizontalCenter
            fontFamily: root.font
            pixelSize: 11
            visible: root.sessionCount > 0
            text: (root.sessionCount > 1 ? "◂  " : "") + root.sessionName + (root.sessionCount > 1 ? "  ▸" : "")
            onClicked: root.sessionIndex = (root.sessionIndex + 1) % root.sessionCount
        }
    }

    // ───────────── screensaver: the crown wandering across the screen ─────────────
    Item {
        id: saverUi
        anchors.fill: parent
        opacity: root.saver ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }

        Item {
            id: mover
            width: 360
            height: crownBox.height + saverClock.height + saverDate.height + 30
            property real vx: 1.1
            property real vy: 0.75
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2

            FrameAnimation {
                running: saverUi.visible
                onTriggered: {
                    var f = Math.min(0.05, frameTime) * 60
                    var W = saverUi.width - mover.width
                    var H = saverUi.height - mover.height
                    var nx = mover.x + mover.vx * f
                    var ny = mover.y + mover.vy * f
                    if (nx <= 0 || nx >= W) { mover.vx = -mover.vx; nx = Math.max(0, Math.min(W, nx)); flash.restart() }
                    if (ny <= 0 || ny >= H) { mover.vy = -mover.vy; ny = Math.max(0, Math.min(H, ny)); flash.restart() }
                    mover.x = nx
                    mover.y = ny
                }
            }

            Item {
                id: crownBox
                width: parent.width
                height: width * 460 / 520
                anchors.horizontalCenter: parent.horizontalCenter
                Image {
                    id: crown
                    anchors.fill: parent
                    source: "images/crown.png"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    visible: false
                }
                MultiEffect {
                    anchors.fill: crown
                    source: crown
                    visible: crown.status === Image.Ready
                    brightness: 0.12 + pulse.v * 0.18
                    shadowEnabled: true
                    shadowColor: "#ff2d2d"
                    shadowBlur: 1.0
                    shadowScale: 1.04
                    shadowOpacity: 0.55 + pulse.v * 0.45
                    blurMax: 48
                }
                rotation: Math.sin(sway.p) * 4
                QtObject { id: pulse; property real v: 0 }
                SequentialAnimation {
                    running: saverUi.visible; loops: Animation.Infinite
                    NumberAnimation { target: pulse; property: "v"; from: 0; to: 1; duration: 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { target: pulse; property: "v"; from: 1; to: 0; duration: 1800; easing.type: Easing.InOutSine }
                }
                QtObject { id: sway; property real p: 0 }
                NumberAnimation { target: sway; property: "p"; from: 0; to: 6.2832; duration: 7000; loops: Animation.Infinite; running: saverUi.visible }
            }
            Text {
                id: saverClock
                anchors.top: crownBox.bottom
                anchors.topMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#ffffff"
                font.family: "monospace"
                font.pixelSize: 54
                font.bold: true
                font.letterSpacing: 4
                style: Text.Outline
                styleColor: "#40ff2d2d"
                text: Qt.formatTime(root.now, "HH:mm:ss")
            }
            Text {
                id: saverDate
                anchors.top: saverClock.bottom
                anchors.topMargin: 2
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#ff2d2d"
                font.pixelSize: 16
                font.letterSpacing: 8
                text: Qt.locale("de_DE").toString(root.now, "dddd · dd.MM.yyyy").toUpperCase()
            }
        }
        Rectangle {   // short red flash when the crown touches an edge
            anchors.fill: parent
            color: "#ff2d2d"
            opacity: 0
            NumberAnimation on opacity { id: flash; running: false; from: 0.07; to: 0; duration: 600; easing.type: Easing.OutQuad }
        }
    }

    // ───────────── idle detection ─────────────
    MouseArea {   // any mouse movement resets the idle timer; a click wakes the login
        anchors.fill: parent
        hoverEnabled: true
        propagateComposedEvents: true
        acceptedButtons: root.saver ? Qt.AllButtons : Qt.NoButton
        onPositionChanged: root.poke()
        onPressed: (mouse) => { root.poke(); mouse.accepted = root.saver }
        onWheel: (wheel) => { root.poke(); wheel.accepted = false }
    }
    Item {   // takes the keyboard while the screensaver runs
        id: saverKeys
        Keys.onPressed: (event) => { root.poke(); event.accepted = true }
    }

    // fade to black after a successful login
    Rectangle {
        id: blackout
        anchors.fill: parent
        color: "#000000"
        opacity: 0
        NumberAnimation on opacity { id: fadeOut; running: false; to: 1; duration: 400 }
    }
}
