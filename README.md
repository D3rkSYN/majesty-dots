# Majesty – red KDE Plasma 6 rice

Red/black KDE Plasma 6 setup on CachyOS, made by **[D3rkSYN](https://github.com/D3rkSYN)**.

![Desktop](screenshots/desktop.png)

![Ultrawide with widgets](screenshots/ultrawide.png)

<p align="center"><img src="screenshots/menu.png" width="700" alt="App launcher"></p>

## What's inside
| Folder | What it is |
|---|---|
| `plasma/plasmoids` | Custom widgets: launcher, music player, system stats |
| `plasma/wallpapers/org.majesty.screensaver` | Lockscreen screensaver (GPU shader digit rain, particles, clock) |
| `color-schemes`, `konsole` | Majesty colour scheme for Plasma + Konsole |
| `kwin-effects/kwin6_effect_majesty_pixels` | Window close effect (red pixelate, fork of Burn-My-Windows, GPLv3) |
| `lockscreen` | Patches the Plasma lockscreen + OSD (restyled login, clock); a pacman hook re-applies it after updates |
| `plymouth` | Boot splash |
| `sddm` | Own Majesty SDDM theme (`install-theme.sh`, digit rain + lockscreen-style login), or a config for the [SilentSDDM](https://github.com/uiriansan/SilentSDDM) theme (`install.sh`) |
| `gamemode` | User service that pauses animations / visualizers while a game is running |
| `terminal` | kitty, cava, fastfetch |

## Install
```sh
git clone https://github.com/D3rkSYN/majesty-dots.git && cd majesty-dots
./install.sh                    # user-level stuff
sudo sh lockscreen/install.sh   # optional, patches system files
sudo sh plymouth/install.sh     # optional, needs your own statue.png + logo.png (see below)
sudo sh sddm/install-theme.sh   # optional, own Majesty SDDM theme
# or: sudo sh sddm/install.sh   # SilentSDDM config instead
```
Then pick the widgets/effects in Plasma settings. Restart plasmashell with
`systemctl --user restart plasma-plasmashell`.

Undo lockscreen patch: `sudo sh lockscreen/unpatch.sh`.

## Updates

Releases are versioned (see [CHANGELOG.md](CHANGELOG.md) and the GitHub releases page).
`install.sh` puts `majesty-update` into `~/.local/bin`:

```sh
majesty-update            # check, show what's new, install the newest release
majesty-update --check    # only check
systemctl --user enable --now majesty-update-check.timer   # weekly check with a desktop notification
```

Panel Colorizer: load the `Majesty` preset, and for monochrome tray icons import the icon fix
(Panel Colorizer settings → Text and icons fix → Import, then restart plasmashell).

The updater only refreshes the user-level parts. If the changelog mentions the lockscreen,
SDDM or Plymouth, re-run those installers with `sudo`.

## Also used (not included, install separately)
- Window open effect: Burn-My-Windows KWin port (`fire`)
- Panel Colorizer, Smart Video Wallpaper Reborn
- Fonts: [Anurati](https://befonts.com/anurati-font.html), [Poppins](https://fonts.google.com/specimen/Poppins) (needed by lockscreen/SDDM – drop them into `lockscreen/files/majesty-fonts/` and `sddm/fonts/` before installing)
- Wallpapers are not included

Use at your own risk – the lockscreen patch modifies files in `/usr/share/plasma`.

## Images not included
Add your own before installing:
- `plasma/wallpapers/org.majesty.screensaver/contents/images/crown.png` – crown shown on the screensaver
- `plymouth/majesty/statue.png`, `plymouth/majesty/logo.png` – boot splash artwork

## Credits
- **Rice, widgets, lockscreen, screensaver, plymouth & gamemode:** [D3rkSYN](https://github.com/D3rkSYN)
- Majesty Pixels effect is based on [Burn-My-Windows](https://github.com/Schneegans/Burn-My-Windows) by Simon Schneegans (GPLv3)
- SDDM theme: [SilentSDDM](https://github.com/uiriansan/SilentSDDM) by uiriansan

If you use or share parts of this rice, please credit D3rkSYN and link back to this repo. ♛
