#!/bin/sh
# run with sudo — installs the Majesty boot splash and rebuilds the initramfs
set -e
D="$(dirname "$(readlink -f "$0")")"
OLD=$(plymouth-set-default-theme)
echo "$OLD" > "$D/previous-theme"
rm -rf /usr/share/plymouth/themes/majesty
cp -a "$D/majesty" /usr/share/plymouth/themes/majesty
plymouth-set-default-theme -R majesty
echo "done. undo: sudo plymouth-set-default-theme -R $OLD"
