import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Majesty OSD — same API as the stock OsdItem
RowLayout {
    id: root

    property int timeout: 1800
    property var osdValue
    property int osdMaxValue: 100
    property string osdAdditionalText: ""
    property string icon
    property bool showingProgress: false

    readonly property color red: "#ff2d2d"
    readonly property color redSoft: "#ff7a7a"
    readonly property color redDeep: "#2a0606"
    readonly property real frac: Math.max(0, Math.min(1, Number(osdValue) / Math.max(1, osdMaxValue)))

    function formatPercent(number) { return i18nc("Percentage value", "%1%", number); }

    spacing: 18
    implicitWidth: 420

    Kirigami.Icon {
        id: iconItem
        Layout.leftMargin: 10
        Layout.preferredWidth: 26
        Layout.preferredHeight: 26
        Layout.alignment: Qt.AlignVCenter
        source: root.icon
        isMask: true
        color: root.red
        visible: valid
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        Layout.topMargin: 6
        Layout.bottomMargin: 6
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: ((root.showingProgress ? root.osdAdditionalText : root.osdValue) ?? "").toString().toUpperCase()
            visible: text !== ""
            elide: Text.ElideRight
            font.family: "Poppins"
            font.pixelSize: 11
            font.letterSpacing: 4
            color: root.redSoft
        }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 12
            visible: root.showingProgress

            Rectangle { id: track; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 2; color: root.redDeep }
            Repeater {
                model: 11
                Rectangle {
                    x: track.width * index / 10; width: 1
                    height: index % 5 === 0 ? 8 : 4
                    anchors.verticalCenter: parent.verticalCenter
                    color: index / 10 <= root.frac ? root.red : root.redDeep
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: track.width * root.frac; height: 2
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "#7a0a0a" }
                    GradientStop { position: 1; color: root.frac > 1.0 ? "#ffd0d0" : root.red } }
                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: track.width * root.frac - 1
                width: 2; height: 12
                color: "#ffffff"
                Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }
    }

    Text {
        Layout.rightMargin: 12
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: 78
        horizontalAlignment: Text.AlignRight
        visible: root.showingProgress
        text: Math.round(Number(root.osdValue))
        font.family: "Anurati"
        font.pixelSize: 34
        font.letterSpacing: 4
        color: Number(root.osdValue) > 100 ? "#ffd0d0" : root.red
    }
}
