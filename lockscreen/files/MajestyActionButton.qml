import QtQuick
import QtQuick.Controls as QQC2

// Text-only action button for the Majesty lockscreen (Sleep, Switch user, ...)
QQC2.AbstractButton {
    id: btn
    FontLoader { id: poppins; source: Qt.resolvedUrl("majesty-fonts/Poppins.ttf") }
    readonly property string label: text.replace(/&(?!&)/g, "").toUpperCase()

    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    implicitWidth: lbl.implicitWidth
    implicitHeight: lbl.implicitHeight + 10

    contentItem: Item {
        Text {
            id: lbl
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.label
            color: btn.hovered || btn.activeFocus ? "#ff2d2d" : "#ff7a7a"
            opacity: btn.hovered || btn.activeFocus ? 1 : 0.7
            font.family: poppins.name
            font.pixelSize: 13
            font.letterSpacing: 5
            Behavior on opacity { NumberAnimation { duration: 160 } }
        }
        Rectangle {
            anchors.horizontalCenter: lbl.horizontalCenter
            anchors.top: lbl.bottom
            anchors.topMargin: 5
            height: 1
            width: btn.hovered || btn.activeFocus ? lbl.width : 0
            color: "#ff2d2d"
            Behavior on width { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        }
    }
    background: null

    Keys.onEnterPressed: clicked()
    Keys.onReturnPressed: clicked()
}
