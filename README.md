# Looky

**Make Windows 11 yours.** A single-file PowerShell + WPF app for customising the taskbar, theme and menus, plus FPS tweaks, RAM tools and a reversible debloat, all with a glassy animated UI.

> Windows 11 · PowerShell 5.1 or 7+ · no install, no dependencies

## Features

- **Taskbar Studio**: live Clear, Acrylic, Fluent Dark and Solid Tint taskbar (no Explorer restart), alignment, size, auto-hide, End Task, and an optional hidden startup task that re-applies it at sign-in.
- **Theme & Colours / Start & Menus / Explorer & Desktop**: dark mode, accent colours, classic right-click menu, file extensions, desktop icons and more.
- **Privacy & System**: turn off ads, tips, tailored experiences and Start menu suggestions.
- **PC Optimization**: power plans, temp cleanup, TRIM, RAM freeing, RAM cache (standby list) clearing.
- **FPS & Gaming**: fullscreen and windowed-game optimisations, background recording off, game CPU priority, network throttling off, and a one-click FPS boost.
- **Debloat**: close background bulk (Teams, Widgets, Phone Link, updaters), keep it closed, remove startup entries, disable junk services, remove preinstalled apps. Startup entries and services are saved so **Restore** puts them back.
- **Presets & Profiles**: one-click looks and exportable/importable `.json` setups.
- **Appearance**: 7 themes plus a custom one, wallpapers, glow effects, interface size, and separate **Fade / Slide / Zoom / Staggered** page animations.
- **Quality of life**: live clock, search across every setting, Undo (Ctrl+Z), search (Ctrl+F), fading hints, smooth open animation.
- **Light on memory**: Low RAM mode, auto-trim, effects pause while minimised.
- **Safe**: your original values are backed up on first run, **Restore Windows Defaults** puts them back, you can create a restore point, and Debloat has a preview that changes nothing.
- **Updates**: a Check for updates button looks for new GitHub releases.

## Run it

**Easiest:** download `Looky.exe` from the [latest release](../../releases/latest) and double-click it. Windows SmartScreen or antivirus may warn because the exe is unsigned and Looky edits settings; the full source is in this repo if you want to check it, or run the script instead:

1. Download `Looky.ps1`.
2. Right-click the file, then **Run with PowerShell**, or from a terminal:

```powershell
powershell -ExecutionPolicy Bypass -File .\Looky.ps1
```

Run it **as administrator** to unlock the settings marked *(admin)*.

If Windows blocks the file after download: right-click it, **Properties**, tick **Unblock**.

## Where things are stored

`%APPDATA%\Looky` holds `config.json`, setup backups (`backup-*.json`), the debloat backup (`bloat-backup.json`) and logs (`error.log`). Use **Repair Looky settings file** in Performance & Fixes if the config ever misbehaves.

## Safety

Looky changes Windows registry values, services and (optionally) removes apps. Backups and Restore buttons are included, but **use it at your own risk**, and create a restore point first if you are unsure. Removed preinstalled apps can be reinstalled from the Microsoft Store.

## Contributing

Found a bug or want a tweak added? Open an issue using the templates. Releases are built automatically: pushing a tag like `v1.2.0` builds `Looky.exe` with GitHub Actions and attaches it with its SHA256 hash.

Issues and pull requests are welcome. Tweaks are defined in the `$Tweaks` list near the top of `Looky.ps1`: add a line with `T`, a description in `$Desc`, and it appears in the UI.

## Credits

- [wilesvi](https://github.com/wilesvi): creator and maintainer
- Built with help from [Claude](https://claude.ai) by Anthropic

## License

MIT, see [LICENSE](LICENSE).
