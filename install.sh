#!/bin/sh
# Installs the user-level parts of the Majesty rice. System parts (lockscreen,
# plymouth, sddm) have their own installers – run those with sudo.
set -e
D="$(cd "$(dirname "$0")" && pwd)"
S="${XDG_DATA_HOME:-$HOME/.local/share}"; C="${XDG_CONFIG_HOME:-$HOME/.config}"
mkdir -p "$S/plasma/plasmoids" "$S/plasma/wallpapers" "$S/color-schemes" "$S/konsole" "$S/kwin/effects" "$HOME/.local/bin" "$C/systemd/user"
cp -r "$D"/plasma/plasmoids/* "$S/plasma/plasmoids/"
cp -r "$D"/plasma/wallpapers/* "$S/plasma/wallpapers/"
cp "$D/color-schemes/Majesty.colors" "$S/color-schemes/"
cp "$D/konsole/Majesty.colorscheme" "$S/konsole/"
cp -r "$D"/kwin-effects/* "$S/kwin/effects/"
install -m755 "$D/gamemode/majesty-gamemode" "$HOME/.local/bin/"
install -m755 "$D/updater/majesty-update" "$HOME/.local/bin/"
cp "$D"/updater/systemd/majesty-update-check.* "$C/systemd/user/"
mkdir -p "$S/majesty"; cp "$D/VERSION" "$S/majesty/VERSION"
cp "$D/gamemode/systemd/majesty-gamemode.service" "$C/systemd/user/"
mkdir -p "$C/panel-colorizer/presets"
[ -e "$C/panel-colorizer/forceForegroundColor.json" ] && cp "$C/panel-colorizer/forceForegroundColor.json" "$C/panel-colorizer/forceForegroundColor.json.bak-$(date +%s)"
cp -r "$D/panel-colorizer/presets/Majesty" "$C/panel-colorizer/presets/"
cp "$D/panel-colorizer/forceForegroundColor.json" "$C/panel-colorizer/"
for p in kitty cava fastfetch; do
  [ -e "$C/$p" ] && cp -r "$C/$p" "$C/$p.bak-$(date +%s)"
  mkdir -p "$C/$p"; cp -r "$D/terminal/$p/"* "$C/$p/"
done
if [ -n "$WAYLAND_DISPLAY$DISPLAY" ]; then plasma-apply-colorscheme Majesty || true; else echo "No Plasma session: apply the Majesty colour scheme in System Settings."; fi
echo "Done ($(cat "$D/VERSION")). Optional: systemctl --user enable --now majesty-gamemode"
echo "Update notifications: systemctl --user enable --now majesty-update-check.timer   (update with: majesty-update)"
echo "System parts: sudo sh lockscreen/install.sh | sudo sh plymouth/install.sh | sudo sh sddm/install.sh"
