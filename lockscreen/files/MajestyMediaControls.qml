import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.private.mpris as Mpris

// Now-playing row for the Majesty lockscreen, same controls as the stock one
Item {
    visible: instantiator.count > 0
    implicitHeight: 52
    implicitWidth: 360
    FontLoader { id: poppins; source: Qt.resolvedUrl("majesty-fonts/Poppins.ttf") }

    component Glyph: QQC2.AbstractButton {
        id: g
        property string glyph
        property int size: 15
        hoverEnabled: true
        focusPolicy: Qt.TabFocus
        implicitWidth: 30; implicitHeight: 30
        background: null
        contentItem: Text {
            text: g.glyph
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: g.hovered ? "#ff2d2d" : "#ff7a7a"
            opacity: g.enabled ? (g.hovered ? 1 : 0.75) : 0.25
            font.pixelSize: g.size
        }
    }

    Repeater {
        id: instantiator
        model: Mpris.MultiplexerModel { }

        RowLayout {
            anchors.fill: parent
            spacing: 12
            enabled: model.canControl

            Rectangle {
                Layout.preferredWidth: 46; Layout.preferredHeight: 46
                color: "#140303"
                border.color: "#ff2d2d"; border.width: 1
                visible: art.status === Image.Ready
                Image {
                    id: art
                    anchors.fill: parent
                    anchors.margins: 2
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    source: model.artUrl
                    sourceSize: Qt.size(92, 92)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: (model.track.length > 0 ? model.track
                          : (model.playbackStatus > Mpris.PlaybackStatus.Stopped ? "Kein Titel" : "Keine Wiedergabe")).toUpperCase()
                    color: "#f2eeee"
                    font.family: poppins.name
                    font.pixelSize: 12
                    font.letterSpacing: 2
                }
                Text {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: (model.artist || model.identity || "").toUpperCase()
                    color: "#ff5a5a"
                    font.family: poppins.name
                    font.pixelSize: 10
                    font.letterSpacing: 3
                }
            }

            Glyph {
                glyph: "⏮"
                visible: model.canGoBack || model.canGoNext
                enabled: model.canGoPrevious
                onClicked: { fadeoutTimer.running = false; model.container.Previous() }
            }
            Glyph {
                glyph: model.playbackStatus === Mpris.PlaybackStatus.Playing ? "⏸" : "⏵"
                size: 19
                onClicked: { fadeoutTimer.running = false; model.container.PlayPause() }
            }
            Glyph {
                glyph: "⏭"
                visible: model.canGoBack || model.canGoNext
                enabled: model.canGoNext
                onClicked: { fadeoutTimer.running = false; model.container.Next() }
            }
        }
    }
}
