# Changelog

All notable changes to Looky are documented here.

## [2.0.0] - Unreleased

### Changed
- Rewrote the interface in the style of Windows 11 Settings: navigation pane, settings cards with a description under every name, toggle switches, segmented controls and an info bar.
- Looky now follows the Windows light or dark mode and accent colour, with a Mica background on Windows 11 22H2 and newer. Light or Dark can be forced in Settings.
- Regrouped the pages: Home, Taskbar, Appearance, Start menu, File Explorer, Privacy, Performance, Gaming, Network, Debloat, Repair, Presets, Settings. All 82 tweaks and all 10 presets are unchanged.
- Settings that need administrator rights carry an Admin badge and are switched off when Looky is not elevated, with a Restart as administrator button on the page.
- "Restore Windows Defaults" is now "Restore my backup" in Settings, which is what it always did. It asks before it runs.
- Search now also matches the description of each setting.

### Added
- Home page with processor, memory and storage use.
- `Looky.ps1 -SelfTest <folder>`: runs the built-in checks and saves a screenshot of every page, without touching your settings.

### Fixed
- The first-run backup stored only on or off for each setting. It now stores the exact registry value, so Restore and Undo put back what was really there, including values Looky would never write itself. Backups made by 1.x still restore.
- Restore no longer hides failures: it lists the settings it could not put back (for example admin settings when Looky is not elevated).
- A damaged `config.json` no longer stops Looky from starting.
- Emptying the Recycle Bin now asks for confirmation.

### Removed
- Looky's own gradient themes and custom theme, animated glow, the Wallpaper page, the splash screen, page-animation and drop-shadow options, the status-bar clock, Low RAM mode and the Looky memory rows. Looky uses the Windows theme now and has no decorative effects left to switch off.
- The Discord Application ID box (an ID already saved in `config.json` is still used).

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
