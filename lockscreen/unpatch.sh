#!/bin/sh
T="${1:-/usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen}"
[ -f "$T/LockScreenUi.qml.orig" ] && mv "$T/LockScreenUi.qml.orig" "$T/LockScreenUi.qml"
rm -rf "$T/MajestyClock.qml" "$T/MajestySentry.qml" "$T/MajestyMainBlock.qml" "$T/MajestyActionButton.qml" "$T/MajestyMediaControls.qml" "$T/majesty-fonts"; sed -i -e '/^Majesty/d' "$T/qmldir"
O=/usr/lib/qt6/qml/org/kde/plasma/workspace/osd
[ -f "$O/OsdItem.qml.orig" ] && mv "$O/OsdItem.qml.orig" "$O/OsdItem.qml"
[ -f "$O/qmldir.orig" ] && mv "$O/qmldir.orig" "$O/qmldir"
rm -f /etc/pacman.d/hooks/majesty-lockscreen.hook
echo "stock lockscreen restored"
