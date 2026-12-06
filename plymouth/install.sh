#!/bin/sh
# run with sudo — installs the Majesty boot splash and rebuilds the initramfs
set -e
D="$(dirname "$(readlink -f "$0")")"
for f in statue.png logo.png; do
  if [ ! -f "$D/majesty/$f" ]; then
    echo "Missing plymouth/majesty/$f – artwork is not included in this repo."
    echo "Add your own statue.png (full-height background) and logo.png, then run again."
    exit 1
  fi
done
OLD=$(plymouth-set-default-theme)
echo "$OLD" > "$D/previous-theme"
rm -rf /usr/share/plymouth/themes/majesty
cp -a "$D/majesty" /usr/share/plymouth/themes/majesty
plymouth-set-default-theme -R majesty
echo "done. undo: sudo plymouth-set-default-theme -R $OLD"
