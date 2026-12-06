#!/bin/sh
# run with sudo
set -e
D="$(dirname "$(readlink -f "$0")")"
install -d /usr/local/share/majesty-lockscreen
cp -a "$D/patch.sh" "$D/unpatch.sh" "$D/files" /usr/local/share/majesty-lockscreen/
/usr/local/share/majesty-lockscreen/patch.sh
install -Dm644 "$D/majesty-lockscreen.hook" /etc/pacman.d/hooks/majesty-lockscreen.hook
echo "done. undo: sudo /usr/local/share/majesty-lockscreen/unpatch.sh"
