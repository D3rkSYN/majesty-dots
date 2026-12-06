#!/bin/sh
# Installs the Majesty SDDM look (SilentSDDM theme config). Run with sudo.
set -e
D="$(cd "$(dirname "$0")" && pwd)"
T=/usr/share/sddm/themes/silent
# Fonts (Anurati, Poppins) and background (majesty.mp4/.png) are not included:
# put your own into this folder if you want them installed.
for f in fonts/Anurati.otf fonts/Poppins.ttf; do if [ -f "$D/$f" ]; then install -Dm644 "$D/$f" /usr/share/fonts/majesty/$(basename $f); fi; done
fc-cache -f /usr/share/fonts/majesty >/dev/null 2>&1 || true
for f in majesty.mp4 majesty.png; do if [ -f "$D/$f" ]; then install -m644 "$D/$f" $T/backgrounds/; fi; done
install -m644 "$D/majesty.conf" $T/configs/majesty.conf
[ -f $T/metadata.desktop.orig ] || cp $T/metadata.desktop $T/metadata.desktop.orig
sed -i 's#^ConfigFile=.*#ConfigFile=configs/majesty.conf#' $T/metadata.desktop
echo "Majesty SDDM installed. Test: sddm-greeter-qt6 --test-mode --theme $T"
