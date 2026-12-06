# Workstation manifests

Declarative package, application, and tool lists consumed by the workstation
bootstrap scripts.

- `browser-extensions.json`: shared browser extension inventory (Chromium IDs and Firefox add-on slugs).
- `brave-settings.json`: six native Brave policies for optional services.
- `apt-packages.txt`: full LMDE system packages.
- `apt-packages-lightweight.txt`: core subset for `--profile lightweight`.
- `flatpak-apps.txt`: full LMDE desktop applications.
- `flatpak-apps-lightweight.txt`: Pika Backup for `--profile lightweight`.
- `Brewfile`: macOS CLI tools, native build dependencies and terminal font.
- `fedora-asahi-packages.txt`: tested Fedora Asahi Remix 45 ARM64 core workstation packages.
- `fedora-asahi-desktop-packages.txt`: KDE Wayland Fcitx5/Mozc and CopyQ packages.
- `fedora-asahi-build-packages.txt`: native build dependencies, including wxGTK/Mesa for Erlang Observer.
- `fedora-asahi-embedded-packages.txt`: optional Nerves/AtomVM/ESP32 build dependencies and USB serial tools (`--only embedded`).
- `Brewfile.colima`: optional Colima and Docker CLI tools (`--only colima`).

CopyQ is managed by APT on LMDE (`copyq` and `copyq-plugins`), DNF on Fedora
Asahi, and the official upstream DMG on macOS through the opt-in `copyq`
bootstrap section. It is intentionally not in the Homebrew Brewfile because the
official cask is disabled.

The Fedora Asahi manifests are consumed by `../fedora-asahi-bootstrap.sh` and
are intentionally scoped to Fedora Asahi Remix on aarch64. They are not generic
Fedora package manifests. Mise-managed tools and language runtimes are declared
in that bootstrap script rather than these DNF manifests.
