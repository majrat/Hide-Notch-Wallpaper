# Security Policy

## Supported Versions

| Version | Supported | Notes |
|---|---|---|
| `v0.2` | Yes | Dependency-free macOS `CoreImage` / `AppKit` release |
| `v0.1` | No | Legacy Python 3.14 + Pillow release (upgrade to `v0.2`) |

## Security & Privacy Guarantees

- **100% Local Execution:** The shortcut makes zero network requests, downloads no remote payloads, and collects no telemetry.
- **Minimal Scope:** Only reads the image file you select, writes the rendered wallpaper to `~/Pictures/Notchless Wallpapers/`, and updates the desktop wallpaper via macOS `NSWorkspace`.
- **Inspectable Source:** The complete shell/JXA script embedded inside the shortcut is published verbatim in [`script.sh`](script.sh).

## Reporting a Vulnerability

If you discover a security issue or unexpected behavior in the shortcut or script:

1. Please open a private report via [GitHub Security Advisories](https://github.com/majrat/Hide-Notch-Wallpaper/security/advisories/new), or open an issue on the repository if it does not involve sensitive details.
2. Include your macOS version, shortcut version (`v0.2`), and steps to reproduce.
