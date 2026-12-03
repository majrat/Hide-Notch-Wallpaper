# Changelog

All notable versions of **Hide Notch Wallpaper** are documented here.

## [v0.2] - 2026-12-02
- **iCloud Link:** https://www.icloud.com/shortcuts/ec9892668c274ad9aa1991f9677fe304

### Changed
- Rewrote the image processor to be **100% dependency-free** using built-in macOS `CoreImage` and `AppKit` via JXA (`osascript -l JavaScript`)—no Python 3.14 or `Pillow` installation needed.
- Upgraded **Full Palette Grade** to perceptual Lab-space palette matching (`CIPalettize` + light `CIDither`), eliminating JPEG block artifacts while keeping smooth Catppuccin Latte colors.
- Preserved multiplicative brightness (`1.06`) and `CIAreaHistogram` 1% auto-contrast for **Soft Pastel Wash** and **Duotone Grade**.
- Added `/usr/bin/sips` PNG conversion fallback for unusual image formats.

---

## [v0.1] - 2026-12-01
- **iCloud Link:** https://www.icloud.com/shortcuts/eac8ca6222a045058df65764bee24cce

### Added
- Initial release with 4 wallpaper styles (`Original`, `Soft Pastel Wash`, `Duotone Grade`, `Full Palette Grade`).
- Automatic notched screen detection (`NSScreen.safeAreaInsets.top`) and 4× supersampled continuous squircle corners (`p=2.4`).
- Automatic wallpaper application via `NSWorkspace`.
- *(Requires Python 3.14 and `Pillow`.)*
