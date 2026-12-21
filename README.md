# Looky

**Make Windows yours.** Looky is a Windows 11 customiser that looks and works like Windows Settings: taskbar effects, appearance, privacy and performance tweaks, gaming and debloat tools, all in one window with instant toggles and an undo button.

Version 2.0.0 - PowerShell 5.1 / 7+, WPF.

![Looky home page](docs/screenshots/home-dark.png)

## Download

Grab `Looky.exe` from the [latest release](https://github.com/wilesvi/Looky/releases/latest) and run it.
Prefer the script? Download `Looky.ps1`, right-click it and choose **Run with PowerShell**.

Windows may show a SmartScreen warning because the exe is not code-signed. Choose **More info > Run anyway**.

## Requirements

- Windows 11 (most tweaks also work on Windows 10)
- PowerShell 5.1 / 7+ with WPF support
- Some options carry an **Admin** badge. They are switched off until you run Looky as administrator; pages that have them show a **Restart as administrator** button.

See [REQUIREMENTS.md](REQUIREMENTS.md) for details.

## What's inside

| Page | What it does |
|---|---|
| Home | Processor, memory and storage at a glance, a scan that suggests the best settings for your PC, one-click boost |
| Taskbar | Live taskbar styles (clear, acrylic blur, fluent dark, solid tint), alignment, icon size, auto-hide, widgets and search buttons |
| Appearance | Dark mode, accent colours, title bars, transparency, snap settings |
| Start menu | Start layout, hide Recommended, Bing search off, classic right-click menu |
| File Explorer | File extensions, hidden files, compact view, Quick access, desktop icons |
| Privacy | Ads, tips, suggestions, tailored experiences and telemetry off |
| Performance | RAM tools, temp cleanup, power plans, hibernation, instant menus, faster shutdown, TRIM |
| Gaming | Game Mode, fullscreen and windowed game optimisations, background recording off, CPU priority and network throttling tweaks, one-click FPS boost |
| Network | Speed test, connection info, fastest-DNS test, DNS switcher, Windows Update sharing, network reset |
| Debloat | Remove preinstalled apps (with a preview first), close unneeded background apps and stop them starting with Windows, switch off junk services |
| Repair | Fix Explorer colours, rebuild the icon cache, SFC / DISM, Store cache reset |
| Presets | One-click looks (Glass Minimalist, Windows 10 Classic, Snappy Performance, Frosted Glass, Minimal & Clean, Privacy Shield, Power User, Gaming Mode, Max Performance, FPS Boost) and export / import of your setup |
| Settings | Light or dark app theme, interface size, backup and restore, Discord presence, update check |

Search every setting with **Ctrl+F**. Every setting has a plain-English description under its name.

## Safety

- On first run Looky saves a **backup** with the exact value of every setting it can change. **Settings > Restore my backup** puts them back.
- **Undo** (or Ctrl+Z) reverses your last toggle, back to the value it had before.
- You can create a **system restore point** from inside Looky (admin).
- Debloat shows a **preview** of what it will remove before it does anything.
- Settings live in `%APPDATA%\Looky`. Errors are logged to `error.log` there.

Tweaks edit Windows settings. Use them at your own risk and keep a restore point handy.

## Look and feel

- Looky follows your Windows light or dark mode and accent colour, and uses the Mica background on Windows 11 22H2 and newer. Force Light or Dark in **Settings**.
- The optional startup task keeps only one copy alive.
- Saving is debounced and heavy jobs run off the UI thread, so the window stays responsive.

## Discord Rich Presence

Optional. Shows "Playing Looky" and your current page in Discord. Needs the Discord desktop app running. Turn it off in **Settings > Integrations**.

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
