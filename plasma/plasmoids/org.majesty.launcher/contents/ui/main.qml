import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.kicker as Kicker
import org.kde.plasma.private.sessions as Sessions
import org.kde.coreaddons as KCoreAddons
import org.kde.kirigami as Kirigami

PlasmoidItem {
    id: root

    // ── palette ────────────────────────────────────────────────────
    readonly property color red:     "#ff2d2d"
    readonly property color redMid:  "#ff5a5a"
    readonly property color redSoft: "#ff7a7a"
    readonly property color redDeep: "#2a0606"
    readonly property color txt:     "#e6dede"
    readonly property color dim:     "#7a6f6f"

    FontLoader { id: anurati; source: "../fonts/Anurati.otf" }
    FontLoader { id: poppins; source: "../fonts/Poppins.ttf" }

    preferredRepresentation: compactRepresentation
    toolTipMainText: "Majesty"
    toolTipSubText: "Applications"

    // ── models ─────────────────────────────────────────────────────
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
            // share the pinned apps with the old Kickoff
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
    readonly property var gridModel: searching
        ? (runnerModel.count > 0 ? runnerModel.modelForRow(0) : null)
        : catModel

    function pickCategory(i) {
        catIndex = Math.max(0, Math.min(i, rootModel.count - 1))
        catModel = rootModel.modelForRow(catIndex)
    }

    // faster, smooth wheel scrolling for the popup views
    readonly property real wheelSpeed: 5.5
    function wheelScroll(view, anim, e) {
        const dy = (e.pixelDelta.y !== 0 ? e.pixelDelta.y * 2.5 : e.angleDelta.y / 120 * 60 * wheelSpeed)
        const maxY = view.originY + Math.max(0, view.contentHeight - view.height)
        const from = anim.running ? anim.to : view.contentY
        anim.stop()
        anim.from = view.contentY
        anim.to = Math.max(view.originY, Math.min(maxY, from - dy))
        anim.start()
    }

    function launch(model, index) {
        if (!model) return
        model.trigger(index, "", null)
        root.expanded = false
    }

    function toggleFavorite(model, index, favoriteId) {
        if (!model || !favoriteId) return
        const fav = rootModel.favoritesModel
        model.trigger(index, fav.isFavorite(favoriteId) ? "_kicker_favorite_remove" : "_kicker_favorite_add",
                      { favoriteModel: fav, favoriteId: favoriteId })
    }

    onExpandedChanged: {
        // only reset root.query: assigning runnerModel.query directly
        // would break its binding to the search field
        if (root.expanded) query = ""
    }

    // ── panel button ───────────────────────────────────────────────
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
            id: crown
            anchors.centerIn: parent
            // the panel island frame sits ~2px left of the widget's own centre
            anchors.horizontalCenterOffset: -2
            width: parent.height * 0.56; height: width
            source: "../icons/crown.svg"
            sourceSize: Qt.size(width * 2, height * 2)
            scale: btn.pressed ? 0.88 : (btn.containsMouse ? 1.08 : 1)
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: btn.containsMouse || root.expanded
                shadowColor: root.red
                shadowBlur: 0.9
                shadowHorizontalOffset: 0; shadowVerticalOffset: 0
            }
        }
    }

    // ── popup ──────────────────────────────────────────────────────
    fullRepresentation: FocusScope {
        id: full
        Layout.preferredWidth: 1000
        Layout.preferredHeight: 640
        Layout.minimumWidth: 860
        Layout.minimumHeight: 560
        focus: true

        property date now: new Date()
        Timer { interval: 30000; running: root.expanded; repeat: true; triggeredOnStart: true
                onTriggered: full.now = new Date() }

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded) { search.text = ""; search.forceActiveFocus(); grid.currentIndex = 0 }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 0

            // ════ SIDEBAR ════════════════════════════════════════
            ColumnLayout {
                Layout.preferredWidth: 250
                Layout.fillHeight: true
                spacing: 0

                // clock header — same look as the desktop clock
                Text {
                    Layout.leftMargin: 18
                    Layout.topMargin: 6
                    text: Qt.locale("en_US").toString(full.now, "dddd").toUpperCase()
                    font.family: anurati.name
                    font.pixelSize: 30
                    font.letterSpacing: 8
                    color: root.red
                }
                Text {
                    Layout.leftMargin: 20
                    Layout.topMargin: 2
                    text: Qt.locale("en_US").toString(full.now, "dd MMM yyyy").toUpperCase()
                          + "   ·   " + Qt.formatTime(full.now, "HH:mm")
                    font.family: poppins.name
                    font.pixelSize: 11
                    font.letterSpacing: 3
                    color: root.redSoft
                }

                // user
                RowLayout {
                    Layout.leftMargin: 18
                    Layout.topMargin: 22
                    Layout.bottomMargin: 18
                    spacing: 12
                    Item {
                        width: 40; height: 40
                        Image {
                            id: face
                            anchors.fill: parent; anchors.margins: 2
                            source: kuser.faceIconUrl
                            // motif sits low/left in the picture: crop to the crown+head so it is centred in the circle
                            sourceSize: Qt.size(512, 512)
                            sourceClipRect: Qt.rect(55, 20, 420, 420)
                            fillMode: Image.PreserveAspectCrop
                            visible: false
                        }
                        Rectangle { id: faceMask; anchors.fill: parent; anchors.margins: 2; radius: width / 2; antialiasing: true; visible: false; layer.enabled: true; layer.smooth: true }
                        MultiEffect {
                            anchors.fill: parent; anchors.margins: 2
                            source: face
                            maskThresholdMin: 0.5; maskSpreadAtMin: 1.0
                            visible: face.status === Image.Ready
                            maskEnabled: true; maskSource: faceMask
                            saturation: -1
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: face.status !== Image.Ready
                            text: "♛"; color: root.red; font.pixelSize: 20
                        }
                        Rectangle { anchors.fill: parent; radius: width / 2; color: "transparent"; border.color: root.red; border.width: 1.5 }
                    }
                    Column {
                        Text {
                            text: (kuser.fullName || kuser.loginName).toUpperCase()
                            font.family: poppins.name; font.pixelSize: 13; font.letterSpacing: 4
                            color: root.txt
                        }
                        Text {
                            text: "YOUR MAJESTY"
                            font.family: poppins.name; font.pixelSize: 9; font.letterSpacing: 4
                            color: root.dim
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true; Layout.leftMargin: 18; Layout.rightMargin: 18
                    height: 1
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: root.red }
                        GradientStop { position: 1; color: "transparent" } }
                }

                // categories
                ListView {
                    id: cats
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.topMargin: 12
                    clip: true
                    model: rootModel
                    currentIndex: root.catIndex
                    NumberAnimation { id: catsAnim; target: cats; property: "contentY"; duration: 200; easing.type: Easing.OutCubic }
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: (e) => { root.wheelScroll(cats, catsAnim, e); e.accepted = true }
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: MouseArea {
                        id: catItem
                        width: ListView.view.width
                        height: 34
                        hoverEnabled: true
                        readonly property bool active: index === root.catIndex && !root.searching
                        onClicked: { root.pickCategory(index); search.text = ""; grid.currentIndex = 0 }
                        onContainsMouseChanged: if (containsMouse && !root.searching) hoverSwitch.restart()
                        Timer { id: hoverSwitch; interval: 180
                                onTriggered: if (catItem.containsMouse) root.pickCategory(index) }

                        Rectangle {
                            anchors.left: parent.left; anchors.leftMargin: 18
                            anchors.verticalCenter: parent.verticalCenter
                            width: catItem.active ? 14 : (catItem.containsMouse ? 6 : 0); height: 2
                            color: root.red
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            x: catItem.active ? 42 : (catItem.containsMouse ? 32 : 22)
                            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            width: parent.width - x - 10
                            elide: Text.ElideRight
                            text: (model.display || "").toUpperCase()
                            font.family: poppins.name
                            font.pixelSize: 12
                            font.letterSpacing: 3
                            color: catItem.active ? root.red : (catItem.containsMouse ? root.txt : root.dim)
                            Behavior on color { ColorAnimation { duration: 150 } }
                        }
                    }
                }

                // power
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10
                    Layout.bottomMargin: 6
                    spacing: 14
                    PowerButton { icon: "system-lock-screen"; tip: "LOCK";     onClicked: { root.expanded = false; session.lock() } }
                    PowerButton { icon: "system-log-out";     tip: "LOGOUT";   onClicked: { root.expanded = false; session.requestLogout() } }
                    PowerButton { icon: "system-reboot";      tip: "REBOOT";   onClicked: { root.expanded = false; session.requestReboot() } }
                    PowerButton { icon: "system-shutdown";    tip: "SHUTDOWN"; danger: true
                                  onClicked: { root.expanded = false; session.requestShutdown() } }
                }
                Text {
                    id: powerTip
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: 4
                    text: " "
                    font.family: poppins.name; font.pixelSize: 9; font.letterSpacing: 5
                    color: root.redSoft
                }
            }

            // vertical divider
            Rectangle {
                Layout.fillHeight: true
                Layout.topMargin: 20; Layout.bottomMargin: 20
                width: 1
                gradient: Gradient {
                    GradientStop { position: 0; color: "transparent" }
                    GradientStop { position: 0.5; color: root.redDeep }
                    GradientStop { position: 1; color: "transparent" }
                }
            }

            // ════ MAIN ═══════════════════════════════════════════
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.leftMargin: 26
                Layout.rightMargin: 14
                spacing: 14

                // search
                Item {
                    Layout.fillWidth: true
                    Layout.topMargin: 10
                    Layout.preferredHeight: 44

                    Kirigami.Icon {
                        id: searchIcon
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: 18; height: 18
                        source: "search"
                        isMask: true
                        color: search.activeFocus ? root.red : root.dim
                    }
                    TextInput {
                        id: search
                        anchors.left: searchIcon.right; anchors.leftMargin: 14
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        font.family: poppins.name
                        font.pixelSize: 18
                        font.letterSpacing: 2
                        color: root.txt
                        selectionColor: "#b21414"
                        selectedTextColor: "#ffffff"
                        cursorDelegate: Rectangle {
                            width: 2; color: root.red
                            SequentialAnimation on opacity { loops: Animation.Infinite; running: true
                                NumberAnimation { to: 0; duration: 500 } NumberAnimation { to: 1; duration: 500 } }
                        }
                        focus: true
                        onTextChanged: { root.query = text; grid.currentIndex = 0 }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: !search.text
                            text: "S E A R C H   T H E   R E A L M"
                            font.family: poppins.name
                            font.pixelSize: 13
                            font.letterSpacing: 3
                            color: root.dim
                        }

                        Keys.onPressed: (e) => {
                            if (e.key === Qt.Key_Escape) {
                                if (text) text = ""; else root.expanded = false
                                e.accepted = true
                            } else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                                root.launch(root.gridModel, Math.max(0, grid.currentIndex)); e.accepted = true
                            } else if (e.key === Qt.Key_Down) {
                                grid.forceActiveFocus(); e.accepted = true
                            }
                        }
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width; height: 1
                        color: root.redDeep
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: search.activeFocus ? parent.width : 0; height: 2
                        color: root.red
                        Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                    }
                }

                // pinned
                Column {
                    Layout.fillWidth: true
                    spacing: 8
                    visible: !root.searching && pinned.count > 0
                    SectionLabel { text: "PINNED" }
                    ListView {
                        id: pinned
                        width: parent.width
                        height: 74
                        orientation: ListView.Horizontal
                        spacing: 6
                        clip: true
                        interactive: contentWidth > width
                        model: rootModel.favoritesModel
                        delegate: AppTile {
                            width: 80; height: 74; iconSize: 36; compact: true
                            onActivated: root.launch(rootModel.favoritesModel, index)
                            onToggleFav: root.toggleFavorite(rootModel.favoritesModel, index, model.favoriteId)
                        }
                    }
                }

                SectionLabel {
                    text: root.searching
                          ? (runnerModel.count > 0 && root.gridModel && root.gridModel.count > 0 ? "RESULTS" : "NOTHING FOUND")
                          : (rootModel.count > 0 ? (rootModel.data(rootModel.index(root.catIndex, 0), Qt.DisplayRole) || "").toUpperCase() : "")
                }

                // app grid
                GridView {
                    id: grid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: root.gridModel
                    readonly property int cols: Math.max(4, Math.floor(width / 118))
                    cellWidth: Math.floor(width / cols)
                    cellHeight: 108
                    maximumFlickVelocity: 6000
                    flickDeceleration: 2500
                    NumberAnimation { id: gridAnim; target: grid; property: "contentY"; duration: 220; easing.type: Easing.OutCubic }
                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                        onWheel: (e) => { root.wheelScroll(grid, gridAnim, e); e.accepted = true }
                    }
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationWraps: false
                    highlightFollowsCurrentItem: true
                    highlight: Item {}
                    delegate: AppTile {
                        width: grid.cellWidth; height: grid.cellHeight
                        selected: GridView.isCurrentItem && grid.activeFocus
                        onActivated: root.launch(grid.model, index)
                        onToggleFav: root.toggleFavorite(grid.model, index, model.favoriteId)
                    }
                    Keys.onPressed: (e) => {
                        if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { root.launch(model, currentIndex); e.accepted = true }
                        else if (e.key === Qt.Key_Escape) { root.expanded = false; e.accepted = true }
                        else if (e.key === Qt.Key_Up && currentIndex < cols) { search.forceActiveFocus(); e.accepted = true }
                        else if (e.text.length > 0 && e.text.trim().length > 0 && !(e.modifiers & Qt.ControlModifier)) {
                            search.text += e.text; search.forceActiveFocus(); e.accepted = true
                        }
                    }

                    // fade the grid out at the bottom edge
                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width; height: 28
                        gradient: Gradient {
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 1; color: "#070707" }
                        }
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignRight
                    text: "RIGHT CLICK  ·  PIN / UNPIN"
                    font.family: poppins.name; font.pixelSize: 8; font.letterSpacing: 3
                    color: "#4a3f3f"
                }
            }
        }

        // ── components ────────────────────────────────────────────
        component SectionLabel: Row {
            property alias text: label.text
            spacing: 10
            Rectangle { width: 14; height: 2; color: root.red; anchors.verticalCenter: parent.verticalCenter }
            Text {
                id: label
                font.family: poppins.name
                font.pixelSize: 10
                font.letterSpacing: 5
                color: root.redSoft
            }
        }

        component PowerButton: MouseArea {
            id: pb
            property string icon
            property string tip
            property bool danger: false
            width: 34; height: 34
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: powerTip.text = containsMouse ? tip : " "
            Rectangle {
                anchors.centerIn: parent
                width: 24; height: 24
                rotation: 45
                color: pb.containsMouse ? (pb.danger ? root.red : "#1a0808") : "transparent"
                border.color: pb.containsMouse ? root.red : root.redDeep
                border.width: 1
                Behavior on color { ColorAnimation { duration: 150 } }
            }
            Kirigami.Icon {
                anchors.centerIn: parent
                width: 14; height: 14
                source: pb.icon
                isMask: true
                color: pb.containsMouse && pb.danger ? "#000000" : (pb.containsMouse ? root.red : root.redSoft)
            }
        }

        component AppTile: MouseArea {
            id: tile
            property int iconSize: 46
            property bool compact: false
            property bool selected: false
            signal activated()
            signal toggleFav()
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: (m) => m.button === Qt.RightButton ? tile.toggleFav() : tile.activated()
            readonly property bool lit: containsMouse || selected

            Rectangle {
                anchors.fill: parent
                anchors.margins: 4
                radius: 10
                color: tile.lit ? "#140707" : "transparent"
                border.color: tile.lit ? Qt.rgba(1, 0.18, 0.18, 0.45) : "transparent"
                border.width: 1
                Behavior on color { ColorAnimation { duration: 140 } }
            }
            Kirigami.Icon {
                id: appIcon
                anchors.horizontalCenter: parent.horizontalCenter
                y: tile.compact ? 8 : 14
                width: tile.iconSize; height: tile.iconSize
                source: model.decoration
                scale: tile.pressed ? 0.9 : (tile.lit ? 1.12 : 1)
                Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
            }
            Text {
                anchors.top: appIcon.bottom; anchors.topMargin: tile.compact ? 6 : 10
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 14
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: model.display || ""
                font.family: poppins.name
                font.pixelSize: tile.compact ? 9 : 11
                font.letterSpacing: 0.5
                color: tile.lit ? root.red : root.txt
                Behavior on color { ColorAnimation { duration: 140 } }
            }
            Rectangle {
                anchors.bottom: parent.bottom; anchors.bottomMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                width: tile.lit ? 22 : 0; height: 2
                color: root.red
                Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
        }
    }
}
