/*
    Majesty login block for the lockscreen: same behaviour as the stock
    MainBlock (SPDX: David Edmundson, LGPL-2.0-or-later), restyled to match
    the Majesty clock: red ring avatar, letter-spaced Poppins, an underline
    password field and an ACCESS DENIED flash on a wrong password.
*/

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.kirigami as Kirigami
import org.kde.kscreenlocker as ScreenLocker

FocusScope {
    id: sessionManager

    // ── interface used by LockScreenUi.qml (same as MainBlock) ──
    property alias passwordInputVisible: passwordLayout.visible
    readonly property alias mainPasswordBox: passwordBox
    property bool lockScreenUiVisible: false
    property alias showPassword: passwordBox.showPassword
    property alias notificationMessage: notificationsLabel.text
    property alias actionItems: actionItemsLayout.children
    property alias actionItemsVisible: actionItemsLayout.visible
    property var userListModel
    property bool showUserList: true
    property alias userList: userHeader
    property Item authenticationTypeItem: null
    property int visibleBoundary: mapFromItem(loginButton, 0, 0).y
    default property alias _children: innerLayout.children

    signal passwordResult(string password)
    signal userSelected()

    // ── style ──
    readonly property color red: "#ff2d2d"
    readonly property color softRed: "#ff5a5a"
    readonly property color paleRed: "#ff7a7a"
    FontLoader { id: poppins; source: Qt.resolvedUrl("majesty-fonts/Poppins.ttf") }
    readonly property string font: poppins.name
    readonly property var user: userListModel && userListModel.count > 0 ? userListModel.get(0) : null
    property real denied: 0

    function playHighlightAnimation() { bounceAnimation.start() }

    function startLogin() {
        const password = passwordBox.text
        loginButton.forceActiveFocus()
        passwordResult(password)
    }

    Connections {
        target: authenticator
        function onFailed(kind) {
            if (kind == 0)
                deniedAnim.restart()
        }
    }
    SequentialAnimation {
        id: deniedAnim
        NumberAnimation { target: sessionManager; property: "denied"; to: 1; duration: 90 }
        PauseAnimation { duration: 1800 }
        NumberAnimation { target: sessionManager; property: "denied"; to: 0; duration: 600 }
    }

    // ── user header: avatar with red ring + spaced name ──
    Column {
        id: userHeader
        visible: sessionManager.showUserList && y > 0
        anchors.bottom: parent.verticalCenter
        anchors.bottomMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 18

        // compatibility with UserList (arrow keys in the password field)
        function decrementCurrentIndex() {}
        function incrementCurrentIndex() {}

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 132; height: 132

            Rectangle {   // soft outer ring
                anchors.centerIn: parent
                width: 132; height: 132; radius: 66
                color: "transparent"
                border.color: sessionManager.red; border.width: 1
                opacity: 0.25 + 0.5 * sessionManager.denied
            }
            Rectangle {   // clip for the round avatar
                id: avatarClip
                anchors.centerIn: parent
                width: 112; height: 112; radius: 56
                color: "#140303"
                Image {
                    id: avatar
                    anchors.fill: parent
                    source: sessionManager.user ? sessionManager.user.icon : ""
                    sourceSize: Qt.size(224, 224)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    visible: false
                }
                Kirigami.ShadowedTexture {
                    anchors.fill: parent
                    source: avatar
                    radius: 56
                    color: "transparent"
                    visible: avatar.status === Image.Ready
                }
                Text {
                    anchors.centerIn: parent
                    visible: avatar.status !== Image.Ready
                    text: (sessionManager.user ? (sessionManager.user.realName || sessionManager.user.name) : "?").charAt(0).toUpperCase()
                    color: sessionManager.red
                    font.family: sessionManager.font
                    font.pixelSize: 48
                }
            }
            Rectangle {   // crisp inner ring
                anchors.centerIn: parent
                width: 116; height: 116; radius: 58
                color: "transparent"
                border.color: sessionManager.red; border.width: 2
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: (sessionManager.user ? (sessionManager.user.realName || sessionManager.user.name) : "").toUpperCase()
            color: sessionManager.softRed
            font.family: sessionManager.font
            font.pixelSize: 26
            font.letterSpacing: 10
        }
    }

    // ── prompts ──
    ColumnLayout {
        id: prompts
        anchors.top: parent.verticalCenter
        anchors.topMargin: 22
        anchors.horizontalCenter: parent.horizontalCenter
        width: 360
        spacing: 14

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            visible: sessionManager.authenticationTypeItem !== null
            children: [sessionManager.authenticationTypeItem]
        }

        Item {
            id: passwordLayout
            Layout.fillWidth: true
            implicitHeight: 64

            Text {   // label above the line
                id: fieldLabel
                anchors.left: parent.left
                anchors.top: parent.top
                text: sessionManager.denied > 0.01 ? "ACCESS DENIED" : "PASSWORT"
                color: sessionManager.denied > 0.01 ? sessionManager.red : sessionManager.paleRed
                opacity: sessionManager.denied > 0.01 ? 1 : (passwordBox.activeFocus || passwordBox.text.length ? 0.9 : 0.6)
                font.family: sessionManager.font
                font.pixelSize: 12
                font.letterSpacing: 5
                font.bold: sessionManager.denied > 0.01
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
                leftPadding: 0; rightPadding: 0; topPadding: 0; bottomPadding: 0
                verticalAlignment: TextInput.AlignVCenter
                echoMode: showPassword ? TextInput.Normal : TextInput.Password
                passwordCharacter: "●"
                passwordMaskDelay: 0
                color: "#f2eeee"
                selectionColor: sessionManager.red
                selectedTextColor: "#ffffff"
                font.family: sessionManager.font
                font.pixelSize: showPassword ? 18 : 16
                font.letterSpacing: showPassword ? 3 : 7
                background: null
                focus: true
                text: PasswordSync.password
                cursorVisible: visible && activeFocus
                cursorDelegate: Rectangle {
                    width: 2; color: sessionManager.red
                    visible: passwordBox.cursorVisible
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: passwordBox.cursorVisible
                        NumberAnimation { to: 0; duration: 450 }
                        NumberAnimation { to: 1; duration: 450 }
                    }
                }

                onAccepted: {
                    if (sessionManager.lockScreenUiVisible)
                        sessionManager.startLogin()
                }

                Connections {
                    target: root
                    function onClearPassword() {
                        passwordBox.forceActiveFocus()
                        passwordBox.text = ""
                        passwordBox.text = Qt.binding(() => PasswordSync.password)
                    }
                    function onNotificationRepeated() {
                        sessionManager.playHighlightAnimation()
                    }
                }
            }
            Binding {
                target: PasswordSync
                property: "password"
                value: passwordBox.text
            }

            // eye toggle, shown while something is typed
            Text {
                anchors.right: loginButton.left
                anchors.rightMargin: 10
                anchors.verticalCenter: passwordBox.verticalCenter
                visible: passwordBox.text.length > 0
                text: passwordBox.showPassword ? "HIDE" : "SHOW"
                color: sessionManager.paleRed
                opacity: eyeMa.containsMouse ? 1 : 0.55
                font.family: sessionManager.font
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
            // keep the field text clear of the eye toggle
            Binding { target: passwordBox; property: "rightPadding"; value: passwordBox.text.length > 0 ? 52 : 0 }

            QQC2.AbstractButton {
                id: loginButton
                Accessible.name: "Unlock"
                anchors.right: parent.right
                anchors.verticalCenter: passwordBox.verticalCenter
                width: 34; height: 34
                hoverEnabled: true
                onClicked: sessionManager.startLogin()
                Keys.onEnterPressed: clicked()
                Keys.onReturnPressed: clicked()
                contentItem: Text {
                    text: "→"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    color: loginButton.hovered || loginButton.activeFocus || passwordBox.text.length ? sessionManager.red : sessionManager.paleRed
                    opacity: loginButton.hovered || passwordBox.text.length ? 1 : 0.5
                    font.family: sessionManager.font
                    font.pixelSize: 22
                }
                background: null
            }

            // the underline
            Rectangle {
                id: underline
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: sessionManager.red
                opacity: 0.35
            }
            Rectangle {   // lit part: grows when focused, full + bright on denied
                anchors.horizontalCenter: underline.horizontalCenter
                anchors.verticalCenter: underline.verticalCenter
                height: sessionManager.denied > 0.01 ? 3 : 2
                width: sessionManager.denied > 0.01 ? underline.width
                     : (passwordBox.text.length ? underline.width : (passwordBox.activeFocus ? underline.width * 0.35 : 0))
                color: sessionManager.denied > 0.01 ? "#ff4040" : sessionManager.red
                Behavior on width { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
            }
            Rectangle {   // glow under the line
                anchors.horizontalCenter: underline.horizontalCenter
                anchors.verticalCenter: underline.verticalCenter
                width: underline.width; height: 14; radius: 7
                color: sessionManager.red
                opacity: 0.18 * Math.max(sessionManager.denied, passwordBox.text.length ? 0.6 : 0)
            }
        }

        Text {
            id: notificationsLabel
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: text.length > 0
            color: sessionManager.paleRed
            font.family: sessionManager.font
            font.pixelSize: 12
            font.letterSpacing: 2
            font.capitalization: Font.AllUppercase
            SequentialAnimation {
                id: bounceAnimation
                NumberAnimation { target: notificationsLabel; property: "scale"; to: 1.08; duration: 140; easing.type: Easing.OutQuad }
                NumberAnimation { target: notificationsLabel; property: "scale"; to: 1.0; duration: 140; easing.type: Easing.InQuad }
            }
        }

        ColumnLayout {   // media controls etc. from LockScreenUi
            id: innerLayout
            Layout.fillWidth: true
            Layout.topMargin: 6
        }

        Item {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 18
            implicitHeight: actionItemsLayout.implicitHeight
            implicitWidth: actionItemsLayout.implicitWidth
            Row {
                id: actionItemsLayout
                anchors.centerIn: parent
                spacing: 44
            }
        }
    }
}
