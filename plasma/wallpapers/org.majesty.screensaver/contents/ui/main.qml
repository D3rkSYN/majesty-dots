import QtQuick
import QtQuick.Effects
import QtQuick.Particles
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    Rectangle {
        id: scene
        anchors.fill: parent
        color: "#000000"

        // dunkler roter Schimmer in der Mitte
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#000000" }
                GradientStop { position: 0.55; color: "#0d0101" }
                GradientStop { position: 1.0; color: "#1a0202" }
            }
        }

        // ---------- Zahlenregen (GPU-Shader) ----------
        ShaderEffect {
            id: rain
            anchors.fill: parent
            property real time: 0
            property size res: Qt.size(width, height)
            property variant atlas: Image { source: "../images/digits.png"; smooth: true; mipmap: true }
            fragmentShader: "../shaders/rain.frag.qsb"
            blending: true
            FrameAnimation {
                running: true
                onTriggered: rain.time += frameTime
            }
        }

        // ---------- Partikel (Qt-Partikelsystem, GPU) ----------
        ParticleSystem { id: sparks }
        Emitter {
            system: sparks
            group: "dot"
            anchors.fill: parent
            emitRate: scene.width * scene.height / 26000 / 14
            lifeSpan: 14000
            lifeSpanVariation: 4000
            size: 5; sizeVariation: 3
            velocity: AngleDirection { angle: 270; angleVariation: 25; magnitude: 14; magnitudeVariation: 10 }
        }
        Emitter {
            system: sparks
            group: "glow"
            anchors.fill: parent
            emitRate: scene.width * scene.height / 26000 / 14 / 4
            lifeSpan: 14000
            lifeSpanVariation: 4000
            size: 26; sizeVariation: 8
            velocity: AngleDirection { angle: 270; angleVariation: 20; magnitude: 12; magnitudeVariation: 8 }
        }
        ImageParticle {
            system: sparks
            groups: ["dot"]
            source: "qrc:///particleresources/glowdot.png"
            color: "#ff3c32"
            colorVariation: 0.05
            alpha: 0.85
            alphaVariation: 0.4
            entryEffect: ImageParticle.Fade
        }
        ImageParticle {
            system: sparks
            groups: ["glow"]
            source: "qrc:///particleresources/glowdot.png"
            color: "#ff2d2d"
            alpha: 0.14
            alphaVariation: 0.06
            entryEffect: ImageParticle.Fade
        }

        // ---------- Krone, die durch den Bildschirm wandert ----------
        Item {
            id: mover
            width: 360
            height: crownBox.height + clock.height + date.height + 30
            property real vx: 1.1
            property real vy: 0.75
            x: (parent.width - width) / 2
            y: (parent.height - height) / 2

            FrameAnimation {
                running: true
                onTriggered: {
                    var f = Math.min(0.05, frameTime) * 60
                    var W = scene.width - mover.width
                    var H = scene.height - mover.height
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
                    source: "../images/crown.png"
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    mipmap: true
                    visible: false
                }
                MultiEffect {
                    id: glow
                    anchors.fill: crown
                    source: crown
                    brightness: 0.12 + pulse.v * 0.18
                    shadowEnabled: true
                    shadowColor: "#ff2d2d"
                    shadowBlur: 1.0
                    shadowScale: 1.04
                    shadowOpacity: 0.55 + pulse.v * 0.45
                    shadowHorizontalOffset: 0
                    shadowVerticalOffset: 0
                    blurMax: 48
                }
                rotation: Math.sin(sway.p) * 4
                QtObject { id: pulse; property real v: 0 }
                SequentialAnimation {
                    running: true; loops: Animation.Infinite
                    NumberAnimation { target: pulse; property: "v"; from: 0; to: 1; duration: 1800; easing.type: Easing.InOutSine }
                    NumberAnimation { target: pulse; property: "v"; from: 1; to: 0; duration: 1800; easing.type: Easing.InOutSine }
                }
                QtObject { id: sway; property real p: 0 }
                NumberAnimation { target: sway; property: "p"; from: 0; to: 6.2832; duration: 7000; loops: Animation.Infinite; running: true }
            }

            Text {
                id: clock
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
                text: Qt.formatTime(now.d, "HH:mm:ss")
            }
            Text {
                id: date
                anchors.top: clock.bottom
                anchors.topMargin: 2
                anchors.horizontalCenter: parent.horizontalCenter
                color: "#ff2d2d"
                font.pixelSize: 16
                font.letterSpacing: 8
                text: Qt.locale("de_DE").toString(now.d, "dddd · dd.MM.yyyy").toUpperCase()
            }
            QtObject { id: now; property var d: new Date() }
            Timer { interval: 1000; running: true; repeat: true; onTriggered: now.d = new Date() }
        }

        // kurzer roter Blitz, wenn die Krone den Rand berührt
        Rectangle {
            id: flashRect
            anchors.fill: parent
            color: "#ff2d2d"
            opacity: 0
            NumberAnimation on opacity { id: flash; running: false; from: 0.07; to: 0; duration: 600; easing.type: Easing.OutQuad }
        }

        // Vignette
        Rectangle {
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
}
