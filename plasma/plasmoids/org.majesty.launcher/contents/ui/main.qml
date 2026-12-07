import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami

// Majesty application menu v2: centred command layout.
// Greeting header, big search, pinned medallions, category chips, list of apps in columns, footer.
PlasmoidItem {
    id: root

    // ── palette (majesty-theme rewrites these hex values for other variants) ──
    readonly property color red:     "#ff2d2d"
    readonly property color redMid:  "#ff5a5a"
    readonly property color redSoft: "#ff7a7a"
    readonly property color redDeep: "#2a0606"
    readonly property color txt:     "#e6dede"
    readonly property color dim:     "#7a6f6f"
    readonly property color line:    "#3a1414"

    FontLoader { id: anurati; source: "../fonts/Anurati.otf" }
    FontLoader { id: poppins; source: "../fonts/Poppins.ttf" }

    preferredRepresentation: compactRepresentation
    toolTipMainText: "Majesty"
    toolTipSubText: "Applications"

    // ── models ──
    Kicker.RootModel {
        id: rootModel
        autoPopulate: false
        appletInterface: root
        appNameFormat: 0
        flat: true
        sorted: true
        showSeparators: false
        showTopLevelItems: true
        showAllApps: true
        showAllAppsCategorized: false
        showRecentApps: false
        showRecentDocs: false
        showPowerSession: false
        showFavoritesPlaceholder: false
        Component.onCompleted: {
            favoritesModel.initForClient("org.kde.plasma.kickoff.favorites.instance-217")
            refresh()
        }
        onRefreshed: root.pickCategory(root.catIndex)
    }
    Kicker.RunnerModel {
        id: runnerModel
        appletInterface: root
        mergeResults: true
        favoritesModel: rootModel.favoritesModel
        query: root.query
    }
    Sessions.SessionManagement { id: session }
    KCoreAddons.KUser { id: kuser }

    property string query: ""
    property int catIndex: 0
    property var catModel: null
    readonly property bool searching: query.length > 0
    readonly property var listModel: searching
        ? (runnerModel.count > 0 ? runnerModel.modelForRow(0) : null)
        : catModel

    function pickCategory(i) {
        catIndex = Math.max(0, Math.min(i, rootModel.count - 1))
        catModel = rootModel.modelForRow(catIndex)
    }
    function launch(model, index) {
        if (!model) return
        model.trigger(index, "", null)
        root.expanded = false
    }
    function toggleFavorite(model, index, favoriteId) {
        if (!model || !favoriteId) return
        const fav = rootModel.favoritesModel
        if (fav.isFavorite(favoriteId)) fav.removeFavorite(favoriteId)
        else fav.addFavorite(favoriteId)
    }
    function wheelScroll(view, anim, e, horizontal) {
        const d = (e.pixelDelta.y !== 0 ? e.pixelDelta.y * 2.5 : e.angleDelta.y / 120 * 300)
        const prop = horizontal ? "contentX" : "contentY"
        const origin = horizontal ? view.originX : view.originY
        const span = horizontal ? view.contentWidth - view.width : view.contentHeight - view.height
        const max = origin + Math.max(0, span)
        const from = anim.running ? anim.to : view[prop]
        anim.stop(); anim.property = prop; anim.from = view[prop]
        anim.to = Math.max(origin, Math.min(max, from - d))
        anim.start()
    }
    onExpandedChanged: if (root.expanded) query = ""

    // ── panel button: the crown ──
    compactRepresentation: MouseArea {
        id: btn
        hoverEnabled: true
        Layout.minimumWidth: height
        Layout.preferredWidth: height
        onClicked: root.expanded = !root.expanded
        Rectangle {
            anchors.centerIn: parent
            width: parent.height * 0.82; height: width
            radius: width / 2
            color: root.red
            opacity: btn.containsMouse || root.expanded ? 0.18 : 0
            Behavior on opacity { NumberAnimation { duration: 200 } }
        }
        Image {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: -1
            width: parent.height * 0.56; height: width
            source: "../icons/cachyos.svg"
            sourceSize: Qt.size(width * 2, height * 2)
            scale: btn.pressed ? 0.88 : (btn.containsMouse ? 1.08 : 1)
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
        }
    }

    // ── popup ──
    fullRepresentation: FocusScope {
        id: full
        Layout.preferredWidth: 720
        Layout.preferredHeight: 560
        Layout.minimumWidth: 640
        Layout.minimumHeight: 480
        focus: true

        property date now: new Date()
        Timer { interval: 20000; running: root.expanded; repeat: true; triggeredOnStart: true
                onTriggered: full.now = new Date() }

        readonly property string greeting: {
            const h = now.getHours()
            return h < 5 ? "GOOD NIGHT" : h < 12 ? "GOOD MORNING" : h < 18 ? "GOOD AFTERNOON" : "GOOD EVENING"
        }

        // one gentle entrance: fade and rise
        property real enter: 1
        NumberAnimation { id: enterAnim; target: full; property: "enter"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) {
                    search.text = ""; search.forceActiveFocus(); list.currentIndex = -1; enterAnim.restart()
                }
            }
        }

        Item {
            id: stage
            anchors.fill: parent
            anchors.margins: 16
            opacity: full.enter
            transform: Translate { y: (1 - full.enter) * 14 }

            // ════ header ════
            Item {
                id: header
                width: parent.width; height: 62

                Image {
                    id: crownBig
                    anchors.verticalCenter: parent.verticalCenter
                    width: 32; height: 32
                    source: "../icons/cachyos.svg"
                    sourceSize: Qt.size(64, 64)
                }
                Column {
                    anchors.left: crownBig.right; anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    Text {
                        text: full.greeting
                        font.family: anurati.name; font.pixelSize: 21; font.letterSpacing: 5
                        color: root.red
                    }
                    Text {
                        text: (kuser.fullName || kuser.loginName).toUpperCase()
                              + "   ·   " + Qt.locale("en_US").toString(full.now, "dddd dd MMM").toUpperCase()
                        font.family: poppins.name; font.pixelSize: 10; font.letterSpacing: 3
                        color: root.dim
                    }
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatTime(full.now, "HH:mm")
                    font.family: anurati.name; font.pixelSize: 28; font.letterSpacing: 3
                    color: root.txt
                }
            }

            // ════ search ════
            Item {
                id: searchBox
                y: header.height + 8
                width: parent.width; height: 42

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: "#0d0606"
                    border.width: 1
                    border.color: search.activeFocus ? root.red : root.line
                    Behavior on border.color { ColorAnimation { duration: 180 } }
                }
                Kirigami.Icon {
                    id: lens
                    anchors.left: parent.left; anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16; height: 16
                    source: "search"
                    isMask: true
                    color: search.activeFocus ? root.red : root.dim
                }
                TextInput {
                    id: search
                    anchors.left: lens.right; anchors.leftMargin: 14
                    anchors.right: hint.left; anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: poppins.name; font.pixelSize: 14
                    color: root.txt
                    selectionColor: root.red; selectedTextColor: "#000000"
                    cursorDelegate: Rectangle {
                        width: 2; color: root.red
                        SequentialAnimation on opacity { loops: Animation.Infinite; running: search.activeFocus
                            NumberAnimation { to: 0; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
                    }
                    focus: true
                    onTextChanged: { root.query = text; list.currentIndex = text ? 0 : -1 }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !search.text
                        text: "Search apps, files, settings …"
                        font: search.font
                        color: root.dim
                    }
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Escape) { if (text) text = ""; else root.expanded = false; e.accepted = true }
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                            root.launch(root.listModel, Math.max(0, list.currentIndex)); e.accepted = true
                        } else if (e.key === Qt.Key_Down) {
                            list.currentIndex = Math.max(0, list.currentIndex); list.forceActiveFocus(); e.accepted = true
                        }
                    }
                }
                Text {
                    id: hint
                    anchors.right: parent.right; anchors.rightMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.searching ? "ENTER ↵" : ""
                    font.family: poppins.name; font.pixelSize: 11; font.letterSpacing: 3
                    color: root.red
                }
            }

            // ════ pinned medallions ════
            Item {
                id: pinBox
                y: searchBox.y + searchBox.height + 14
                width: parent.width
                height: visible ? 92 : 0
                visible: !root.searching && pinned.count > 0

                SectionTitle { id: pinTitle; text: "PINNED" }
                ListView {
                    id: pinned
                    anchors.top: pinTitle.bottom; anchors.topMargin: 8
                    width: parent.width; height: 70
                    orientation: ListView.Horizontal
                    spacing: 6
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: rootModel.favoritesModel
                    NumberAnimation { id: pinAnim; target: pinned; duration: 220; easing.type: Easing.OutCubic }
                    WheelHandler { onWheel: (e) => { root.wheelScroll(pinned, pinAnim, e, true); e.accepted = true } }
                    delegate: MouseArea {
                        id: med
                        width: 72; height: 70
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: (m) => m.button === Qt.RightButton
                            ? root.toggleFavorite(rootModel.favoritesModel, index, model.favoriteId)
                            : root.launch(rootModel.favoritesModel, index)
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 2
                            width: 44; height: 44; radius: 22
                            color: med.containsMouse ? root.redDeep : "transparent"
                            border.width: 1
                            border.color: med.containsMouse ? root.red : root.line
                            Behavior on border.color { ColorAnimation { duration: 160 } }
                            Kirigami.Icon {
                                anchors.centerIn: parent
                                width: 24; height: 24
                                source: model.decoration
                                scale: med.pressed ? 0.9 : 1
                            }
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 52
                            width: parent.width - 6
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: model.display || ""
                            font.family: poppins.name; font.pixelSize: 9
                            color: med.containsMouse ? root.txt : root.dim
                        }
                    }
                }
            }

            // ════ category chips ════
            ListView {
                id: chips
                y: pinBox.y + pinBox.height + (pinBox.visible ? 8 : 0)
                width: parent.width; height: root.searching ? 0 : 26
                visible: !root.searching
                orientation: ListView.Horizontal
                spacing: 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: rootModel
                NumberAnimation { id: chipAnim; target: chips; duration: 220; easing.type: Easing.OutCubic }
                WheelHandler { onWheel: (e) => { root.wheelScroll(chips, chipAnim, e, true); e.accepted = true } }
                delegate: MouseArea {
                    id: chip
                    readonly property bool active: index === root.catIndex
                    readonly property bool named: (model.display || "").length > 0
                    visible: named
                    width: named ? chipText.implicitWidth + 24 : -chips.spacing; height: 26
                    hoverEnabled: true
                    onClicked: { root.pickCategory(index); list.currentIndex = -1; list.positionViewAtBeginning() }
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: chip.active ? root.red : (chip.containsMouse ? root.redDeep : "transparent")
                        border.width: 1
                        border.color: chip.active ? root.red : (chip.containsMouse ? root.redMid : root.line)
                        Behavior on color { ColorAnimation { duration: 160 } }
                    }
                    Text {
                        id: chipText
                        anchors.centerIn: parent
                        text: (model.display || "").toUpperCase()
                        font.family: poppins.name; font.pixelSize: 9; font.letterSpacing: 2
                        font.weight: chip.active ? Font.DemiBold : Font.Normal
                        color: chip.active ? "#0a0000" : (chip.containsMouse ? root.txt : root.dim)
                    }
                }
            }

            // ════ app list: rows in columns ════
            SectionTitle {
                id: listTitle
                y: (root.searching ? searchBox.y + searchBox.height + 14 : chips.y + chips.height + 12)
                text: root.searching
                      ? (root.listModel && root.listModel.count > 0 ? "RESULTS" : "NOTHING FOUND")
                      : (rootModel.count > 0
                         ? (rootModel.data(rootModel.index(root.catIndex, 0), Qt.DisplayRole) || "").toUpperCase() : "")
            }
            GridView {
                id: list
                anchors.top: listTitle.bottom; anchors.topMargin: 6
                anchors.bottom: footer.top; anchors.bottomMargin: 8
                width: parent.width
                clip: true
                model: root.listModel
                readonly property int cols: 3
                cellWidth: Math.floor(width / cols)
                cellHeight: 44
                currentIndex: -1
                boundsBehavior: Flickable.StopAtBounds
                highlight: Item {}
                NumberAnimation { id: listAnim; target: list; duration: 240; easing.type: Easing.OutCubic }
                WheelHandler { onWheel: (e) => { root.wheelScroll(list, listAnim, e, false); e.accepted = true } }
                delegate: MouseArea {
                    id: row
                    width: list.cellWidth; height: list.cellHeight
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    readonly property bool lit: containsMouse || (GridView.isCurrentItem && list.activeFocus)
                                                || (GridView.isCurrentItem && root.searching)
                    onClicked: (m) => m.button === Qt.RightButton
                        ? root.toggleFavorite(list.model, index, model.favoriteId)
                        : root.launch(list.model, index)

                    Rectangle {
                        anchors.fill: parent; anchors.margins: 3
                        radius: 8
                        color: row.lit ? root.redDeep : "transparent"
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }
                    Rectangle {      // red accent bar that slides in
                        x: 3; y: 12
                        width: 2; height: parent.height - 24
                        color: root.red
                        opacity: row.lit ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: 140 } }
                    }
                    Kirigami.Icon {
                        id: ic
                        x: row.lit ? 14 : 10
                        anchors.verticalCenter: parent.verticalCenter
                        width: 22; height: 22
                        source: model.decoration
                        Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                    }
                    Column {
                        anchors.left: ic.right; anchors.leftMargin: 9
                        anchors.right: parent.right; anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: model.display || ""
                            font.family: poppins.name; font.pixelSize: 12
                            color: row.lit ? "#ffffff" : root.txt
                        }
                        Text {
                            width: parent.width
                            visible: text.length > 0
                            elide: Text.ElideRight
                            text: model.description || ""
                            font.family: poppins.name; font.pixelSize: 8
                            color: row.lit ? root.redSoft : root.dim
                        }
                    }
                }
                Keys.onPressed: (e) => {
                    if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.launch(model, currentIndex); e.accepted = true }
                    else if (e.key === Qt.Key_Escape) { root.expanded = false; e.accepted = true }
                    else if (e.key === Qt.Key_Up && currentIndex < cols) { search.forceActiveFocus(); e.accepted = true }
                    else if (e.text.length > 0 && e.text.trim().length > 0 && !(e.modifiers & Qt.ControlModifier)) {
                        search.text += e.text; search.forceActiveFocus(); e.accepted = true
                    }
                }
            }

            // ════ footer ════
            Item {
                id: footer
                anchors.bottom: parent.bottom
                width: parent.width; height: 42
                Rectangle { width: parent.width; height: 1; color: root.line }

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 4
                    spacing: 12
                    Item {
                        width: 28; height: 28
                        Image { id: face; anchors.fill: parent; source: kuser.faceIconUrl; visible: false
                                fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96) }
                        Rectangle { id: faceMask; anchors.fill: parent; radius: 14; visible: false; layer.enabled: true }
                        MultiEffect { anchors.fill: parent; source: face; maskEnabled: true; maskSource: faceMask
                                      visible: face.status === Image.Ready }
                        Rectangle { anchors.fill: parent; radius: 14; color: "transparent"; border.color: root.red; border.width: 1 }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "RIGHT CLICK TO PIN"
                        font.family: poppins.name; font.pixelSize: 9; font.letterSpacing: 3
                        color: root.dim
                    }
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 4
                    spacing: 6
                    PowerBtn { icon: "system-lock-screen"; label: "LOCK";    onClicked: { root.expanded = false; session.lock() } }
                    PowerBtn { icon: "system-suspend";     label: "SLEEP";   onClicked: { root.expanded = false; session.suspend() } }
                    PowerBtn { icon: "system-log-out";     label: "LOG OUT"; onClicked: { root.expanded = false; session.requestLogout() } }
                    PowerBtn { icon: "system-reboot";      label: "RESTART"; onClicked: { root.expanded = false; session.requestReboot() } }
                    PowerBtn { icon: "system-shutdown";    label: "SHUT DOWN"; hot: true
                               onClicked: { root.expanded = false; session.requestShutdown() } }
                }
                Text {      // label of the hovered power button
                    id: powerLabel
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 4
                    font.family: poppins.name; font.pixelSize: 9; font.letterSpacing: 4
                    color: root.red
                }
            }
        }

        // ── components ──
        component SectionTitle: Row {
            property alias text: st.text
            spacing: 10
            Rectangle { width: 16; height: 1; color: root.red; anchors.verticalCenter: parent.verticalCenter }
            Text { id: st; font.family: poppins.name; font.pixelSize: 9; font.letterSpacing: 4; color: root.redMid }
        }

        component PowerBtn: MouseArea {
            id: pb
            property string icon
            property string label
            property bool hot: false
            width: 30; height: 30
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: powerLabel.text = containsMouse ? label : ""
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: pb.containsMouse ? (pb.hot ? root.red : root.redDeep) : "transparent"
                border.width: 1
                border.color: pb.containsMouse ? root.red : "transparent"
                Behavior on color { ColorAnimation { duration: 140 } }
            }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 15; height: 15
                source: pb.icon
                isMask: true
                color: pb.containsMouse ? (pb.hot ? "#0a0000" : root.txt) : root.dim
            }
        }
    }
}
