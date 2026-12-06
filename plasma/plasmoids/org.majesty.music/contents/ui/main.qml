import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import QtQuick.Particles
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.private.mpris as Mpris
import org.kde.plasma.plasma5support as P5Support

PlasmoidItem {
    id: root
    readonly property bool gamePaused: Plasmoid.configuration.GamePaused
    onGamePausedChanged: console.log("majesty-music gamePaused:", gamePaused)

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: fullRepresentation

    // same palette as the modern clock (day / date / time)
    readonly property color red:     "#ff2d2d"
    readonly property color redMid:  "#ff5a5a"
    readonly property color redSoft: "#ff7a7a"
    readonly property color redDeep: "#2a0606"

    FontLoader { id: anurati; source: "../fonts/Anurati.otf" }
    FontLoader { id: poppins; source: "../fonts/Poppins.ttf" }

    Mpris.Mpris2Model { id: mpris }
    readonly property var player: mpris.currentPlayer
    readonly property bool hasTrack: !!player && !!(player.track || player.artist)
    readonly property bool playing: !!player && player.playbackStatus === Mpris.PlaybackStatus.Playing
    readonly property real pos: player ? player.position : 0
    readonly property real rawLen: player ? player.length : 0
    // livestreams report garbage lengths → treat anything > 24 h as unknown
    readonly property real len: (rawLen > 0 && rawLen < 86400e6) ? rawLen : 0
    readonly property bool live: hasTrack && len === 0
    readonly property real progress: len > 0 ? Math.min(1, pos / len) : 0

    // ── cover resolving ──
    // Flatpak browsers (Opera GX, …) report covers in their *private* /tmp, which
    // the host can't see. Find the file through the sandboxed process
    // (/proc/<pid>/root/tmp/…) and copy it into ~/.cache/majesty-music.
    readonly property string rawArt: player ? (player.artUrl || "") : ""
    property string artSrc: ""
    property string artCmd: ""
    onRawArtChanged: resolveArt()
    Component.onCompleted: resolveArt()
    function resolveArt() {
        const u = String(rawArt)
        const m = u.match(/^file:\/\/(\/tmp\/[A-Za-z0-9._-]+)$/)
        if (!m) { artCmd = ""; artSrc = u; return }
        const f = m[1]
        artCmd = "f='" + f + "'; [ -r \"$f\" ] && { echo \"file://$f\"; exit 0; }; "
               + "for r in /proc/[0-9]*/root; do if [ -r \"$r$f\" ]; then "
               + "d=\"${XDG_CACHE_HOME:-$HOME/.cache}/majesty-music\"; mkdir -p \"$d\"; rm -f \"$d\"/cover-*; "
               + "o=\"$d/cover-$(date +%s%N)\"; cp \"$r$f\" \"$o\" && echo \"file://$o\"; exit 0; fi; done"
        coverExec.connectSource(artCmd)
    }
    P5Support.DataSource {
        id: coverExec
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source)
            if (source !== root.artCmd) return   // track changed meanwhile
            root.artSrc = String(data["stdout"] || "").trim()
        }
    }

    Timer {
        interval: 1000; repeat: true
        running: root.playing
        onTriggered: root.player?.updatePosition()
    }

    function fmt(us) {
        if (!us || us < 0) return "00:00"
        const s = Math.floor(us / 1e6)
        return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0")
    }

    fullRepresentation: Item {
        id: full
        Layout.minimumWidth: 600
        Layout.minimumHeight: 300
        Layout.preferredWidth: 896
        Layout.preferredHeight: 320

        readonly property int lineWidth: 520   // ≈ width of "SUNDAY"

        // ── embers: red sparks drift up while music plays ──
        ParticleSystem {
            id: embers
            anchors.fill: parent
            running: (root.playing || emberEmitter.emitRate > 0) && !root.gamePaused
        }
        ImageParticle {
            system: embers
            source: "qrc:///particleresources/glowdot.png"
            color: "#ff3a2a"
            colorVariation: 0.08
            alpha: 0.0
            alphaVariation: 0.3
            entryEffect: ImageParticle.Fade
        }
        Emitter {
            id: emberEmitter
            system: embers
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: full.lineWidth + 120
            height: 30
            enabled: root.playing
            emitRate: 9
            lifeSpan: 4200
            lifeSpanVariation: 1500
            size: 7
            sizeVariation: 5
            endSize: 1
            velocity: AngleDirection { angle: 270; angleVariation: 18; magnitude: 34; magnitudeVariation: 18 }
            acceleration: PointDirection { y: -4; xVariation: 6 }
        }
        Wander { system: embers; anchors.fill: parent; xVariance: 30; pace: 40 }

        // ── ghost cover: grayscale, blurred, radially faded into the black ──
        Item {
            id: ghost
            anchors.centerIn: col
            width: 300; height: 300
            opacity: root.hasTrack ? (root.playing ? 0.30 : 0.12) : 0
            Behavior on opacity { NumberAnimation { duration: 1200; easing.type: Easing.InOutQuad } }

            Image {
                id: art
                anchors.fill: parent
                source: root.artSrc
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
            }
            Canvas {
                id: fadeMask
                anchors.fill: parent
                visible: false
                layer.enabled: true
                onPaint: {
                    const c = getContext("2d")
                    const r = width / 2
                    const g = c.createRadialGradient(r, r, 0, r, r, r)
                    g.addColorStop(0.0, "white")
                    g.addColorStop(0.45, "rgba(255,255,255,0.7)")
                    g.addColorStop(1.0, "transparent")
                    c.clearRect(0, 0, width, height)
                    c.fillStyle = g
                    c.fillRect(0, 0, width, height)
                }
            }
            MultiEffect {
                anchors.fill: parent
                source: art
                visible: art.status === Image.Ready
                saturation: -1.0
                contrast: 0.25
                blurEnabled: true; blur: 0.35; blurMax: 32
                maskEnabled: true
                maskSource: fadeMask
                maskSpreadAtMin: 1.0
                maskThresholdMin: 0.0
            }
        }

        ColumnLayout {
            id: col
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: parent.width
            spacing: 10

            // ── ── N O W   P L A Y I N G ── ──
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: full.lineWidth
                spacing: 16
                Rectangle {
                    Layout.fillWidth: true; height: 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" }
                        GradientStop { position: 1; color: root.red } }
                }
                Text {
                    text: root.playing ? "NOW PLAYING" : (root.hasTrack ? "PAUSED" : "SILENT")
                    font.family: poppins.name
                    font.pixelSize: 12
                    font.letterSpacing: 8
                    color: root.redSoft
                    opacity: root.playing ? 1 : 0.6
                }
                Rectangle {
                    Layout.fillWidth: true; height: 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: root.red }
                        GradientStop { position: 1; color: "transparent" } }
                }
            }

            // ── title (Anurati) — marquee when too long ──
            Item {
                id: titleClip
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                Layout.preferredWidth: Math.min(full.width - 40, titleText.implicitWidth)
                Layout.preferredHeight: titleText.implicitHeight
                clip: true

                Text {
                    id: titleText
                    text: (root.hasTrack ? root.player.track : "SILENCE").toUpperCase()
                    font.family: anurati.name
                    font.pixelSize: 40
                    font.letterSpacing: 14
                    color: root.red
                    readonly property bool overflow: implicitWidth > titleClip.width + 1
                    onTextChanged: { x = 0; marquee.restart() }

                    SequentialAnimation on x {
                        id: marquee
                        running: titleText.overflow && !root.gamePaused
                        loops: Animation.Infinite
                        PauseAnimation { duration: 3000 }
                        NumberAnimation {
                            to: titleClip.width - titleText.implicitWidth
                            duration: Math.max(1, (titleText.implicitWidth - titleClip.width) * 30)
                            easing.type: Easing.InOutQuad
                        }
                        PauseAnimation { duration: 2000 }
                        NumberAnimation { to: 0; duration: 1000; easing.type: Easing.InOutQuad }
                    }
                }
            }

            // artist — like the date line
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: full.width - 40
                text: root.hasTrack ? (root.player.artist || "UNKNOWN").toUpperCase() : "NO PLAYER"
                elide: Text.ElideRight
                horizontalAlignment: Text.AlignHCenter
                font.family: poppins.name
                font.pixelSize: 18
                font.letterSpacing: 4
                color: root.redMid
            }

            // ── ⏮ ━━━━━●───── ⏭ ──
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 10
                spacing: 18

                CtrlButton { icon: "media-skip-backward"; size: 16
                    enabled: !!root.player && root.player.canGoPrevious
                    onClicked: root.player.Previous() }

                Item {
                    Layout.preferredWidth: full.lineWidth - 90
                    Layout.preferredHeight: 16

                    Rectangle {
                        id: track
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 1
                        color: root.redDeep
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: track.width * root.progress; height: 2
                        gradient: Gradient { orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 0.35; color: root.red } }
                        Behavior on width { NumberAnimation { duration: 950 } }
                    }
                    // ticks every 10 %
                    Repeater {
                        model: 11
                        Rectangle {
                            x: track.width * index / 10; width: 1
                            height: index % 5 === 0 ? 7 : 4
                            anchors.verticalCenter: parent.verticalCenter
                            color: index / 10 <= root.progress ? root.red : root.redDeep
                        }
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: track.width * root.progress - width / 2
                        width: 2; height: seekArea.containsMouse ? 16 : 12
                        color: "#ffffff"
                        visible: root.hasTrack
                        Behavior on x { NumberAnimation { duration: 950 } }
                        Behavior on height { NumberAnimation { duration: 150 } }
                        layer.enabled: true
                        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: root.red
                            shadowBlur: 1.0; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                    }
                    MouseArea {
                        id: seekArea
                        anchors.fill: parent
                        anchors.margins: -6
                        hoverEnabled: true
                        enabled: !!root.player && root.player.canSeek && root.len > 0
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: (m) => root.player.position =
                            Math.max(0, Math.min(1, (m.x - 6) / track.width)) * root.len
                    }
                }

                CtrlButton { icon: "media-skip-forward"; size: 16
                    enabled: !!root.player && root.player.canGoNext
                    onClicked: root.player.Next() }
            }

            // time — like the clock's "- HH:mm:ss -"
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.live ? "- ● LIVE  " + root.fmt(root.pos) + " -" : "- " + root.fmt(root.pos) + " / " + root.fmt(root.len) + " -"
                font.family: poppins.name
                font.pixelSize: 18
                font.letterSpacing: 4
                color: root.redSoft
            }

            // play / pause — diamond
            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                Layout.preferredWidth: 46; Layout.preferredHeight: 46

                Rectangle {
                    anchors.centerIn: parent
                    width: 32; height: 32
                    rotation: 45
                    color: playMa.containsMouse ? root.red : "transparent"
                    border.color: root.red; border.width: 1.5
                    Behavior on color { ColorAnimation { duration: 180 } }
                    SequentialAnimation on scale {
                        running: root.playing && !playMa.containsMouse && !root.gamePaused; loops: Animation.Infinite
                        NumberAnimation { to: 1.08; duration: 1400; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 1.0;  duration: 1400; easing.type: Easing.InOutSine }
                    }
                }
                Kirigami.Icon {
                    anchors.centerIn: parent
                    width: 16; height: 16
                    source: root.playing ? "media-playback-pause" : "media-playback-start"
                    isMask: true
                    color: playMa.containsMouse ? "#000000" : root.red
                }
                MouseArea {
                    id: playMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !!root.player
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.player.PlayPause()
                }
            }
        }

        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: (e) => { if (root.player) root.player.changeVolume(e.angleDelta.y > 0 ? 0.05 : -0.05, true) }
        }
    }

    component CtrlButton: Item {
        id: btn
        property string icon
        property int size: 16
        signal clicked()
        Layout.preferredWidth: size + 10
        Layout.preferredHeight: size + 10
        opacity: enabled ? 1 : 0.3

        Kirigami.Icon {
            anchors.centerIn: parent
            width: btn.size; height: btn.size
            source: btn.icon
            isMask: true
            color: ma.containsMouse ? "#ffffff" : root.redSoft
            scale: ma.pressed ? 0.85 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
        }
        MouseArea {
            id: ma
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }
}
