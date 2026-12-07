# Changelog

All notable changes to the Majesty rice. Versions follow `MAJOR.MINOR.PATCH`;
`majesty-update` shows the section of every version newer than yours.

## [1.2.0] - 2026-12-07
### Changed
- Launcher: CachyOS logo (in Majesty red) replaces the crown on the panel button and in the menu header.
- Konsole: background image opacity lowered to 24 % for a calmer terminal
  (tip: use a blurred, darkened copy of your wallpaper image).
### Added
- Panel Colorizer files: the `Majesty` preset and `forceForegroundColor.json`, which draws all
  app tray icons (Steam, Epic, Vesktop, YouTube Music …) monochrome like the system icons.
  `install.sh` copies them to `~/.config/panel-colorizer/`; import the icon fix in
  Panel Colorizer → Text and icons fix → Import.
- New menu screenshot in the README.
### Note
- If the menu still opens at an old, bigger size, Plasma remembered a size you once dragged it to:
  resize it once by dragging its edge.

## [1.1.0] - 2026-12-07
### Changed
- Application menu redesigned: centred layout with a time-based greeting, big search,
  pinned apps as round medallions, category chips and a three-column app list with
  descriptions. Smaller footprint (720 × 560).
### Fixed
- Right click to pin/unpin apps works again (uses the favourites model directly).
### Added
- Versioned releases, `CHANGELOG.md` and the `majesty-update` updater
  (optional weekly update check with a desktop notification).

## [1.0.0] - 2026-12-06
- First release: plasmoids (launcher, music, stats), video wallpaper, colour scheme,
  Konsole scheme, KWin effects, game mode service, lockscreen patch, Plymouth and
  SDDM themes, terminal configs.
