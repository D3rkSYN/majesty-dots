import QtQuick

// Lockscreen clock in the style of the desktop "Advanced Modern Clock"
Item {
    id: clock
    implicitWidth: col.implicitWidth
    implicitHeight: col.implicitHeight
    width: implicitWidth
    height: implicitHeight

    readonly property var en: Qt.locale("en_US")
    property date now: new Date()

    FontLoader { id: anurati; source: Qt.resolvedUrl("majesty-fonts/Anurati.otf") }
    FontLoader { id: poppins; source: Qt.resolvedUrl("majesty-fonts/Poppins.ttf") }

    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: clock.now = new Date()
    }

    Column {
        id: col
        spacing: 6

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.en.toString(clock.now, "dddd").toUpperCase()
            font.family: anurati.name
            font.pixelSize: 110
            font.letterSpacing: 30
            color: "#ff2d2d"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: clock.en.toString(clock.now, "dd MMM yyyy").toUpperCase()
            font.family: poppins.name
            font.pixelSize: 24
            font.letterSpacing: 6
            color: "#ff5a5a"
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "- " + Qt.formatTime(clock.now, "HH:mm:ss") + " -"
            font.family: poppins.name
            font.pixelSize: 24
            font.letterSpacing: 6
            color: "#ff7a7a"
        }
    }
}
