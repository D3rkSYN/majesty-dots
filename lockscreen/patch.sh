#!/bin/sh
# Applies the Majesty clock to a Plasma lockscreen directory. Idempotent.
# usage: patch.sh [lockscreen-dir]
set -e
SRC="$(dirname "$(readlink -f "$0")")/files"
T="${1:-/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen}"
UI="$T/LockScreenUi.qml"
[ -f "$UI" ] || { echo "no $UI"; exit 1; }
cp "$SRC/MajestyClock.qml" "$T/"
mkdir -p "$T/majesty-fonts"; if [ -d "$SRC/majesty-fonts" ]; then cp "$SRC/majesty-fonts/"* "$T/majesty-fonts/"; fi  # fonts not shipped, see README
grep -q "MajestyClock" "$T/qmldir" 2>/dev/null || echo "MajestyClock 1.0 MajestyClock.qml" >> "$T/qmldir"
if ! grep -q "MajestyClock {" "$UI"; then
    cp "$UI" "$UI.orig"
    # swap the stock clock for ours, placed where the desktop clock sits
    sed -i \
        -e 's/^\(\s*\)Clock {$/\1MajestyClock {/' \
        -e '/MajestyClock {/,/^\s*}/{
              s/^\(\s*\)anchors.horizontalCenter: parent.horizontalCenter/\1x: Math.max(40, parent.width * 0.1417 - width \/ 2)/
              s/^\(\s*\)y: (mainBlock.userList.y + mainStack.y)\/2 - height\/2/\1y: parent.height * 0.07/
              /Layout.alignment: Qt.AlignBaseline/d
            }' "$UI"
fi
grep -q "MajestyClock {" "$UI" && echo "majesty lockscreen applied to $T"

# ── restyled login block ──
for f in MajestyMainBlock.qml MajestyActionButton.qml MajestyMediaControls.qml; do cp "$SRC/$f" "$T/"; done
for t in MajestyMainBlock MajestyActionButton MajestyMediaControls; do
    grep -q "^$t " "$T/qmldir" 2>/dev/null || echo "$t 1.0 $t.qml" >> "$T/qmldir"
done
sed -i -e 's/^\(\s*\)initialItem: MainBlock {$/\1initialItem: MajestyMainBlock {/' \
       -e 's/^\(\s*\)ActionButton {$/\1MajestyActionButton {/' \
       -e 's/source: "MediaControls.qml"/source: "MajestyMediaControls.qml"/' "$UI"
grep -q "MajestyMainBlock {" "$UI" && echo "majesty login applied to $T"

# ── sentry turret (opt-in: MAJESTY_SENTRY=1) ──
if [ "${MAJESTY_SENTRY:-0}" = 1 ] || [ -e "$(dirname "$(readlink -f "$0")")/sentry.enabled" ]; then
cp "$SRC/MajestySentry.qml" "$T/"
grep -q "MajestySentry" "$T/qmldir" 2>/dev/null || echo "MajestySentry 1.0 MajestySentry.qml" >> "$T/qmldir"
if ! grep -q "MajestySentry {" "$UI"; then
    sed -i '0,/^\(\s*\)DropShadow {$/s//\1MajestySentry {\
\1    id: sentry\
\1    anchors.fill: parent\
\1    targetX: lockScreenRoot.mouseX\
\1    targetY: lockScreenRoot.mouseY\
\1    active: lockScreenRoot.uiVisible\
\1    typing: mainBlock.mainPasswordBox.text.length > 0\
\1    lockTarget: mainBlock.mainPasswordBox\
\1}\
\
\1DropShadow {/' "$UI"
    sed -i 's/^\(\s*\)rejectPasswordAnimation.start();$/&\n\1sentry.fire();/' "$UI"
fi
grep -q "MajestySentry {" "$UI" && echo "majesty sentry applied to $T"
fi


# ── OSD (volume / brightness popup) ──
O="${2:-/usr/lib/qt6/qml/org/kde/plasma/workspace/osd}"
if [ -f "$O/OsdItem.qml" ]; then
    [ -f "$O/OsdItem.qml.orig" ] || cp "$O/OsdItem.qml" "$O/OsdItem.qml.orig"
    [ -f "$O/qmldir.orig" ] || cp "$O/qmldir" "$O/qmldir.orig"
    cp "$SRC/osd/OsdItem.qml" "$O/OsdItem.qml"
    sed -i '/^prefer /d' "$O/qmldir"   # load the files on disk, not the compiled-in copy
    echo "majesty osd applied to $O"
fi
