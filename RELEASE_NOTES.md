## Looky v2.0.0

Looky 2.0 is a rewrite of the app with a new interface modelled on Windows 11 Settings, and a backup that restores your settings exactly.

### New interface
- Navigation on the left, settings as cards with a description under every name, and proper Windows 11 toggle switches.
- Follows your Windows light or dark mode and accent colour, with a Mica background on Windows 11 22H2 and newer. You can force Light or Dark in **Settings**.
- A new **Home** page shows processor, memory and storage use and the recommended actions.
- Pages are regrouped: Home, Taskbar, Appearance, Start menu, File Explorer, Privacy, Performance, Gaming, Network, Debloat, Repair, Presets and Settings.
- Settings that need administrator rights carry an **Admin** badge and are switched off until you press **Restart as administrator**, instead of failing when clicked.

### Safer
- The first-run backup now stores the exact value of every setting, so **Restore my backup** and **Undo** put back what was really there.
- Restore asks before it runs and tells you which settings it could not restore.
- A damaged settings file no longer stops Looky from starting.
- Emptying the Recycle Bin now asks first.

### Removed
- Looky's own gradient themes, glow, wallpaper page, splash screen, page-animation and shadow options, status-bar clock and Low RAM mode. Looky now uses the Windows theme and has no decorative effects to switch off.

### Upgrading
Your settings, backups and exported setups from 1.x keep working. Presets and all 82 tweaks are unchanged.

### Downloads
- **Looky.exe** - packaged Windows application, built by GitHub Actions.
- **Looky.ps1** - PowerShell source, for users who prefer to run the script directly.

The executable is unsigned, so Windows SmartScreen may display a warning. Only run it if you trust the source and have verified the download.
