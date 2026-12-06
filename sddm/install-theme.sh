#!/bin/sh
# Installs the own Majesty SDDM theme (no SilentSDDM needed) and makes it active. Run with sudo.
# Fonts are not included: put Anurati.otf / Poppins.ttf into sddm/fonts/ first.
set -e
D="$(cd "$(dirname "$0")" && pwd)"
T=/usr/share/sddm/themes/majesty
rm -rf $T
cp -r "$D/majesty-theme" $T
for f in Anurati.otf Poppins.ttf; do if [ -f "$D/fonts/$f" ]; then install -Dm644 "$D/fonts/$f" $T/fonts/$f; fi; done
chmod -R a+rX $T
printf '[General]\nInputMethod=\nGreeterEnvironment=\n\n[Theme]\nCurrent=majesty\n' > /etc/sddm.conf.d/20-majesty.conf
echo "Majesty SDDM theme active. Test: sddm-greeter-qt6 --test-mode --theme $T"
