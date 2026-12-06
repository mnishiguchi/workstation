# Provisioning reference

Use the [platform setup guides](../docs/README.md#setup) for prerequisites,
bootstrap commands and verification. Run these scripts as your regular
desktop user from the workstation checkout. Use the root
[`install.sh`](../docs/configuration.md) for user configuration alone.

See the [desktop, browser and recovery guides](docs/README.md) for optional
setup, policy checks and rollback.

## Repository map

| Path | Purpose |
| --- | --- |
| [`debian/`](debian/) | System software installers and uninstallers for Debian/LMDE |
| [`user/`](user/) | Per-user tools, developer setup, and settings backup helpers |
| [`manifests/`](manifests/) | APT, Homebrew, and Fedora Asahi package manifests; managed Cinnamon/Fcitx state |
| [`docs/`](docs/) | Platform setup and recovery guides |

## Top-level tools

| Script | Purpose |
| --- | --- |
| [`fedora-asahi-bootstrap.sh`](fedora-asahi-bootstrap.sh) | Restore or check the tested Fedora Asahi Remix ARM64 KDE workstation; optional `embedded` section |
| [`macos-bootstrap.sh`](macos-bootstrap.sh) | Restore or check the macOS terminal development environment |
| [`macos/colima-setup.sh`](macos/colima-setup.sh) | Optional Colima CLI setup (does not start a VM) |
| [`bin/colima-smoke-test`](bin/colima-smoke-test) | Disposable Docker Compose integration test |
| [`macos/copyq-install.sh`](macos/copyq-install.sh) | Verify/install the official CopyQ macOS DMG; optional, explicit nested-signature repair |
| [`lm-bootstrap.sh`](lm-bootstrap.sh) | Restore or check LMDE full/lightweight profiles by section |
| [`lm-desktop-settings.sh`](lm-desktop-settings.sh) | Capture, restore, or compare Cinnamon and Fcitx settings |
| [`lm-networkmanager-connections.sh`](lm-networkmanager-connections.sh) | Back up, encrypt, and restore NetworkManager profiles |
| [`lm-usb-writer.sh`](lm-usb-writer.sh) | Download, authenticate, write, and verify an LMDE installer USB |

The bootstrap and USB writer must be started as the desktop user. They request
`sudo` only for the operations that need it. The NetworkManager helper documents
which subcommands elevate privileges in its [guide](docs/networkmanager-connections.md).

## Safety conventions

- Run scripts from this checkout so relative manifests and companion scripts can
  be found.
- Start per-user scripts without `sudo`. System installers request elevation
  when needed.
- Uninstallers preserve user data by default where practical; destructive purge
  options are explicit.
- Keep NetworkManager exports encrypted because connection profiles can contain
  Wi-Fi passwords and VPN secrets.
