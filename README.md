# Looky

**Make Windows yours.** Looky is a Windows 11 customiser with a glass-style interface: taskbar effects, themes, privacy and performance tweaks, FPS and debloat tools, all in one window with instant toggles and an undo button.

Version 1.3.0 - PowerShell 5.1 / 7+, WPF.

## Download

Grab `Looky.exe` from the [latest release](https://github.com/wilesvi/Looky/releases/latest) and run it.
Prefer the script? Download `Looky.ps1`, right-click it and choose **Run with PowerShell**.

Windows may show a SmartScreen warning because the exe is not code-signed. Choose **More info > Run anyway**.

## Requirements

- Windows 11 (most tweaks also work on Windows 10)
- PowerShell 5.1 / 7+ with WPF support
- Some options are marked **(admin)**. Run Looky as administrator to use them.

See [REQUIREMENTS.md](REQUIREMENTS.md) for details.

## What's inside

| Page | What it does |
|---|---|
| Taskbar Studio | Live taskbar styles (clear, acrylic blur, fluent dark, solid tint), alignment, icon size, auto-hide, widgets and search buttons |
| Theme & Colours | Dark mode, accent colours, title bars, transparency, snap settings |
| Start & Menus | Classic right-click menu, Start layout, hide Recommended, Bing search off |
| Explorer & Desktop | File extensions, hidden files, compact view, desktop icons |
| Privacy & System | Ads, tips, suggestions and tailored experiences off |
| PC Optimization | Instant menus, faster shutdown, power plans, temp cleanup, RAM tools, TRIM, hibernation |
| Performance & Fixes | Low RAM mode, one-click boost, restart Explorer, rebuild icon cache, network reset, SFC / DISM, Store cache reset |
| FPS & Gaming | Game Mode, fullscreen and windowed game optimisations, background recording off, CPU priority and network throttling tweaks, one-click FPS boost |
| Debloat | Remove preinstalled apps (with a preview first), close unneeded background apps and stop them starting with Windows, switch off junk services |
| Presets & Profiles | One-click looks (Glass Minimalist, Windows 10 Classic, Snappy Performance, Frosted Glass, Minimal & Clean, Privacy Shield, Power User, Gaming Mode, Max Performance, FPS Boost) and export / import of your setup |
| Wallpaper | Looky background wallpapers or your own image, optionally set as the Windows wallpaper |
| Settings | Themes (Liquid Glass Lite, Midnight, Ocean, Rose, Emerald, Sunset, Graphite, Custom), animations, shadows, interface size, update check, Discord presence |

Search every setting with **Ctrl+F**. Hover any row for a plain-English description in the status bar.

## Safety

- On first run Looky saves a **backup** of your current settings. **Restore Windows Defaults** (top bar) puts them back.
- **Undo** (or Ctrl+Z) reverses your last toggle.
- You can create a **system restore point** from inside Looky (admin).
- Debloat shows a **preview** of what it will remove before it does anything.
- Settings live in `%APPDATA%\Looky`. Errors are logged to `error.log` there.

Tweaks edit Windows settings. Use them at your own risk and keep a restore point handy.

## Keeping Looky light

- Low RAM mode turns off glow, shadows, animations and wallpaper.
- Looky trims its own memory, and the optional startup task keeps only one copy alive.
- Toggle changes are debounced and heavy jobs run off the UI thread, so the window stays responsive.

## Discord Rich Presence

Optional. Shows "Playing Looky" and your current page in Discord. Needs the Discord desktop app running. Set your own Application ID in **Settings** if you want it under your own app.

## Updates

**Settings > Check for updates** looks at the latest GitHub release and opens the download page if there is a newer version.

## Documentation

- [Changelog](CHANGELOG.md)
- [Release notes](RELEASE_NOTES.md)
- [Requirements](REQUIREMENTS.md)
- [Security policy](SECURITY.md)
- [Contributing](CONTRIBUTING.md)

## Contributors

- [wilesvi](https://github.com/wilesvi) — creator and maintainer
- DeepSeek V4.1 Flash Free — AI coding assistant via [OpenCode](https://opencode.ai), helping with code, docs and automation

## License

Looky is licensed under the [MIT License](LICENSE).
