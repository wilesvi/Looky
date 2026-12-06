## Looky v1.3.0

Looky v1.3.0 publishes the current PowerShell application source from the `main` branch and improves how Windows releases are built and distributed.

### What's included
- The current `Looky.ps1` application source is included in the repository and as a release download.
- GitHub Actions automatically builds `Looky.exe` from that source when the `v1.3.0` tag is published.
- The release workflow generates a SHA-256 checksum for the executable and includes it in the release description.
- Project documentation now includes the changelog, requirements, contribution guidance, and security policy.

### Downloads
- **Looky.exe** — packaged Windows application, built by GitHub Actions.
- **Looky.ps1** — PowerShell source, for users who prefer to run the script directly.

### Notes
This release focuses on source availability and release packaging; it does not claim unverified new application features. The executable is unsigned, so Windows SmartScreen may display a warning. Only run it if you trust the source and have verified the download.
