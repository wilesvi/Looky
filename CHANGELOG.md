# Changelog

All notable changes to Looky are documented here.

## [1.3.0] - 2026-12-06

### Added
- Published the current PowerShell application source as `Looky.ps1` in the repository and as a release download.
- Added an automated GitHub Actions release build that packages `Looky.exe` from the PowerShell source when a version tag is published.
- Added SHA-256 checksum generation for the packaged executable, included in the release description.
- Added project documentation for requirements, contributing, security, and release information.

### Release assets
- `Looky.exe` — Windows executable built by the release workflow.
- `Looky.ps1` — PowerShell application source.

### Notes
- This release focuses on publishing the current application source and improving the release/distribution process. No unverified user-facing application feature changes are claimed here.
- The executable is unsigned, so Windows SmartScreen may display a warning.

## [1.2.3]

### Added
- FPS & Gaming and Debloat pages.
- FPS Boost preset.
- Status-bar clock and fading tooltips.
- Update checking and optional Discord Rich Presence.

### Improved
- Background-app management, including closing selected apps and preventing
  them from starting with Windows.
- Debounced saving and smoother taskbar and interface-size changes to keep
  the interface responsive.

### Safety and compatibility
- Debloat previews removals before applying them.
- Looky provides backup, undo, restore-defaults, and system-restore-point
  options for supported changes.
- The downloadable executable is unsigned, so Windows SmartScreen may show
  a warning.
