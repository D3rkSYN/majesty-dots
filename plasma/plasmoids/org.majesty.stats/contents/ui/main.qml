import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksysguard.sensors as Sensors

PlasmoidItem {
    id: root
    readonly property bool gamePaused: Plasmoid.configuration.GamePaused
    onGamePausedChanged: console.log("majesty-stats gamePaused:", gamePaused)
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground | PlasmaCore.Types.ConfigurableBackground
    preferredRepresentation: fullRepresentation

    readonly property color red:     "#ff2d2d"
    readonly property color redMid:  "#ff5a5a"
    readonly property color redSoft: "#ff7a7a"
    readonly property color redDeep: "#2a0606"

    component S: Sensors.Sensor { updateRateLimit: 1000 }
    S { id: cpu;     sensorId: "cpu/all/usage" }
    S { id: cpuT;    sensorId: "cpu/all/maximumTemperature" }
    S { id: cpuF;    sensorId: "cpu/all/averageFrequency" }
    S { id: gpu;     sensorId: "gpu/gpu0/usage" }
    S { id: gpuT;    sensorId: "gpu/gpu0/temperature" }
    S { id: vram;    sensorId: "gpu/gpu0/usedVram" }
    S { id: vramT;   sensorId: "gpu/gpu0/totalVram" }
    S { id: ram;     sensorId: "memory/physical/usedPercent" }
    S { id: ramU;    sensorId: "memory/physical/used" }
    S { id: down;    sensorId: "network/all/download" }
    S { id: up;      sensorId: "network/all/upload" }

    function n(v) { return isNaN(Number(v)) ? 0 : Number(v) }
    function gib(b) { return (n(b) / 1073741824).toFixed(1) + " GIB" }

    // CPU history for the sparkline
    property var hist: []
    Timer {
        interval: 1000; running: !root.gamePaused; repeat: true
        onTriggered: {
            const h = root.hist.slice(-59); h.push(root.n(cpu.value)); root.hist = h
        }
    }

    fullRepresentation: Item {
        Layout.minimumWidth: 600
        Layout.minimumHeight: 280
        Layout.preferredWidth: 896
        Layout.preferredHeight: 300

        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: 560
            spacing: 12

            // ── ── S Y S T E M ── ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 16
                Rectangle { Layout.fillWidth: true; height: 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: "transparent" } GradientStop { position: 1; color: root.red } } }
                Text { text: "SYSTEM"; font.family: "Poppins"; font.pixelSize: 12; font.letterSpacing: 8; color: root.redSoft }
                Rectangle { Layout.fillWidth: true; height: 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: root.red } GradientStop { position: 1; color: "transparent" } } }
            }

            StatRow { label: "CPU";  frac: root.n(cpu.value) / 100; big: Math.round(root.n(cpu.value)); unit: "%"
                      extra: Math.round(root.n(cpuT.value)) + "°  ·  " + (root.n(cpuF.value) / 1000).toFixed(1) + " GHZ" }
            StatRow { label: "GPU";  frac: root.n(gpu.value) / 100; big: Math.round(root.n(gpu.value)); unit: "%"
                      extra: Math.round(root.n(gpuT.value)) + "°  ·  " + root.gib(vram.value) }
            StatRow { label: "RAM";  frac: root.n(ram.value) / 100; big: Math.round(root.n(ram.value)); unit: "%"
                      extra: root.gib(ramU.value) }

            // network + cpu sparkline
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 4
                spacing: 18
                Text { Layout.preferredWidth: 52; text: "NET"; font.family: "Poppins"; font.pixelSize: 11; font.letterSpacing: 4; color: root.redSoft }
                Text { text: "↓ " + down.formattedValue; font.family: "Poppins"; font.pixelSize: 13; font.letterSpacing: 1; color: "#e6dede" }
                Text { text: "↑ " + up.formattedValue;   font.family: "Poppins"; font.pixelSize: 13; font.letterSpacing: 1; color: "#9a8f8f" }
                Item { Layout.fillWidth: true }
                Canvas {
                    id: spark
                    Connections { target: root; function onHistChanged() { spark.requestPaint() } }
                    Layout.preferredWidth: 160; Layout.preferredHeight: 26
                    onPaint: {
                        const c = getContext("2d"); c.clearRect(0, 0, width, height)
                        const h = root.hist; if (h.length < 2) return
                        const step = width / 59
                        c.beginPath()
                        for (let i = 0; i < h.length; i++) {
                            const x = width - (h.length - 1 - i) * step
                            const y = height - (h[i] / 100) * (height - 2) - 1
                            i === 0 ? c.moveTo(x, y) : c.lineTo(x, y)
                        }
                        c.strokeStyle = "#ff2d2d"; c.lineWidth = 1.5; c.stroke()
                        c.lineTo(width, height); c.lineTo(width - (h.length - 1) * step, height); c.closePath()
                        const g = c.createLinearGradient(0, 0, 0, height)
                        g.addColorStop(0, "rgba(255,45,45,0.35)"); g.addColorStop(1, "rgba(255,45,45,0)")
                        c.fillStyle = g; c.fill()
                    }
                }
            }
        }
    }

    component StatRow: RowLayout {
        id: row
        property string label
        property real frac: 0
        property int big: 0
        property string unit: ""
        property string extra: ""
        Layout.fillWidth: true
        spacing: 18

        Text { Layout.preferredWidth: 52; text: row.label; font.family: "Poppins"; font.pixelSize: 11; font.letterSpacing: 4; color: root.redSoft }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 14
            readonly property real f: Math.max(0, Math.min(1, row.frac))
            Rectangle { id: tr; anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 1; color: root.redDeep }
            Repeater {
                model: 11
                Rectangle {
                    x: tr.width * index / 10; width: 1; height: index % 5 === 0 ? 7 : 4
                    anchors.verticalCenter: parent.verticalCenter
                    color: index / 10 <= parent.f ? root.red : root.redDeep
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: tr.width * parent.f; height: 2
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: "transparent" } GradientStop { position: 0.4; color: root.red } }
                Behavior on width { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: tr.width * parent.f - 1; width: 2; height: 12; color: "#ffffff"
                Behavior on x { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
            }
        }

        Row {
            Layout.preferredWidth: 96
            layoutDirection: Qt.RightToLeft
            spacing: 2
            Text { text: row.unit; font.family: "Poppins"; font.pixelSize: 12; color: root.redMid; anchors.bottom: parent.bottom; anchors.bottomMargin: 4 }
            Text { text: row.big; font.family: "Anurati"; font.pixelSize: 30; font.letterSpacing: 3; color: root.red }
        }
        Text {
            Layout.preferredWidth: 150
            text: row.extra
            font.family: "Poppins"; font.pixelSize: 11; font.letterSpacing: 2
            color: "#9a8f8f"
        }
    }
}
