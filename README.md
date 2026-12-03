# Hide Notch Wallpaper

A zero-dependency macOS Apple Shortcut for notched MacBooks that fits any wallpaper cleanly below the menu bar notch with a pure-black top bar and macOS-style continuous squircle corners—plus optional Catppuccin Latte color grades.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/comparison-dark.png">
  <img alt="Hide Notch Wallpaper — MacBook Display Comparison" src="assets/comparison-latte.png">
</picture>

---

## Install (Latest: `v0.2`)

- **iCloud Link (`v0.2` — Recommended):** [Get Hide Notch Wallpaper v0.2](https://www.icloud.com/shortcuts/ec9892668c274ad9aa1991f9677fe304)
- **Direct Download (`v0.2`):** Download [`Hide Notch Wallpaper.shortcut`](Hide%20Notch%20Wallpaper.shortcut) (Apple-signed) and double-click to import into the **Shortcuts** app.

### One-Time macOS Setting
Because this shortcut runs a local script to read your display notch height and render the wallpaper:
1. Open **Shortcuts** → **Settings** (`⌘,`) → **Advanced**.
2. Enable **Allow Running Scripts**.

> **Zero external dependencies (`v0.2`):** No Python, Homebrew, or `pip` packages required. Everything runs using built-in macOS frameworks (`AppKit`, `CoreImage`, `CoreGraphics`, and `sips` as a format fallback).

---

## Wallpaper Styles

1. **Original (No Tint)** — Preserves original colors with Lanczos scaling, black notch bar, and smooth squircle corners.
2. **Catppuccin Latte - Soft Pastel Wash** — Soft pastel contrast with a subtle `#EFF1F5` wash.
3. **Catppuccin Latte - Duotone Grade** — 1% auto-contrast luminance mapped across `#4C4F69` → `#7287FD` → `#EFF1F5`.
4. **Catppuccin Latte - Full Palette Grade** — Perceptual Catppuccin Latte 26-color palette grade blended smoothly over the image.

Generated wallpapers are saved to `~/Pictures/Notchless Wallpapers/` and automatically applied to your notched display(s).

---

## Versions

| Version | Notes | iCloud Link |
|---|---|---|
| **`v0.2`** *(Latest)* | Dependency-free rewrite using built-in macOS `CoreImage` / `AppKit` (no Python or Pillow required), improved palette grading without JPEG block artifacts, and `/usr/bin/sips` fallback. | [Install v0.2](https://www.icloud.com/shortcuts/ec9892668c274ad9aa1991f9677fe304) |
| **`v0.1`** *(Legacy)* | Initial release using Python 3.14 + `Pillow` (`PIL`). Requires Python 3.14 at `/Library/Frameworks/Python.framework/Versions/3.14/bin/python3` and `pip install pillow`. | [Install v0.1](https://www.icloud.com/shortcuts/eac8ca6222a045058df65764bee24cce) |

See [CHANGELOG.md](CHANGELOG.md) and [Releases](../../releases) for full release notes.

---

## Transparency & Security Audit

You can inspect all 3 actions directly inside the Shortcuts app before running it, or read the exact script in [`script.sh`](script.sh):

1. **Select File** — Prompts you to choose one image file.
2. **Run Shell Script (`/bin/zsh`)** — Runs **100% locally**:
   - **No network requests**, no analytics, and no third-party binaries.
   - Reads your screen dimensions and `safeAreaInsets.top` via `NSScreen` to match your exact display and notch height.
   - Renders the processed PNG to `~/Pictures/Notchless Wallpapers/`.
   - Applies the wallpaper to your notched display(s) via `NSWorkspace`.
3. **Show Notification** — Displays `"Notchless Wallpaper Applied"` with the output resolution and filename.

---

## Support

If you find this shortcut useful, you can support my work on Ko-fi:

[![Support on Ko-fi](https://img.shields.io/badge/Ko--fi-Support%20majrat-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/majrat)

