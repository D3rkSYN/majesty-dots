import QtQuick
import QtQuick.Controls as QQC2

// Text-only button in the Majesty style (same look as the lockscreen action buttons)
QQC2.AbstractButton {
    id: btn
    property string fontFamily: "Poppins"
    property int pixelSize: 13

    hoverEnabled: true
    focusPolicy: Qt.TabFocus
    implicitWidth: lbl.implicitWidth
    implicitHeight: lbl.implicitHeight + 10

    contentItem: Item {
        Text {
            id: lbl
            anchors.horizontalCenter: parent.horizontalCenter
            text: btn.text.toUpperCase()
            color: btn.hovered || btn.activeFocus ? "#ff2d2d" : "#ff7a7a"
            opacity: btn.hovered || btn.activeFocus ? 1 : 0.7
            font.family: btn.fontFamily
            font.pixelSize: btn.pixelSize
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
