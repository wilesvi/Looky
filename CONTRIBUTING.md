# Contributing to Looky

Thanks for your interest in improving Looky.

## Before making changes

1. Check existing issues and discussions for related work.
2. Keep changes focused and explain why they are needed.
3. Do not include credentials, tokens, personal files, machine-specific
   configuration, or unredacted logs.
4. Test changes on Windows.

## Testing

Run the built-in self-test before you open a pull request:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Looky.ps1 -SelfTest .\selftest
```

It checks the tweak table, the presets and backup / restore on a scratch registry
key, then saves a screenshot of every page in light and dark mode to that folder.
It keeps its data in that folder too, so your own Looky settings are not touched.
The screenshots show a placeholder PC name and the default accent colour, so they
are safe to attach to a pull request.

## Pull requests

Please include:
- A clear summary and reason for the change.
- The Windows and PowerShell versions used for testing.
- Screenshots for visible UI changes, where useful.
- Known limitations or risks.

## Changes that modify Windows

Changes to Windows settings, services, startup behaviour, privacy settings,
or installed applications should explain exactly what is changed and how
users can reverse it. Debloat changes should preserve a clear preview before
removals are applied.
