# Workstation philosophy

Prefer native tools, distribution packages, and official installers. Keep
workflows and shortcuts familiar across platforms. Add dependencies when they
fill a verified gap and justify their maintenance cost.

Keep changes scoped to the affected platform and preserve working user
configuration. Automate settings after trying them on real hardware. Document
intentional differences and distinguish verified behavior from experiments.

## Platform choices

| Function | LMDE / Cinnamon | Fedora Asahi / KDE | macOS |
| --- | --- | --- | --- |
| Launcher | Rofi (Super+Space) | KRunner (Super+Space) | Spotlight |
| Clipboard history | CopyQ | Klipper under evaluation, CopyQ installed | CopyQ |
| Screenshots | Flameshot (Super+Shift+S, Print) | Spectacle (Super+Shift+S) | Native screenshot tool |
| File manager | Nemo | Dolphin | Finder |
| System packages | APT | DNF | Homebrew |

Fish, Alacritty, Neovim, Mise, the official Codex CLI installer, and the shared
snippet engine are common across platforms. Keep reusable snippet data separate
from the platform launchers.

On Fedora Asahi, start with KDE's native tools. Rofi's scriptable menus and
CopyQ's scripting are examples of capabilities to evaluate separately. Use the
official Slack and Discord web apps in Brave while evaluating calls,
notifications and screen sharing. See the
[Fedora Asahi applications guide](../installers/docs/fedora-asahi-applications.md).

## Consistency across machines

Prefer Caps Lock as Ctrl with Shift+Caps Lock retaining ordinary Caps Lock
(`caps:ctrl_shifted_capslock`) on XKB desktops. When the native rules lack it,
use `caps:ctrl_modifier` until the preferred option is available. Do not patch
system XKB or add remapping services just to remove this difference. macOS has
no native XKB equivalent; its keyboard behavior is managed separately.

Display text scaling, hardware drivers and optional development toolchains
are local choices. LMDE supports a lightweight profile without changing the
shared dotfiles, application sources, security or shortcut policy. The full
profile remains the default. A working older machine need not match a new
machine's performance; prioritize productive use and tested backups over
exhaustive benchmarking.

## Repository boundaries

- The root checkout holds user configuration, shared commands, snippet data and
  advisory diagnostics. Use `install.sh` to manage configuration links.
- `installers/` owns system and runtime provisioning, package manifests and
  desktop restore. Keep provisioning and configuration independently runnable.

## Verification

Read the applicable [platform guide](README.md#setup) before changing setup
behavior. Test drift detection, installation and repeat runs where applicable.
Run focused regressions in `tests/` and `installers/test/`. For provisioning
script changes, also run `(cd installers && ./test/lint.sh)`.

Record design decisions in [`docs/adr/`](adr/) and dated experiments, live
checks and remaining limitations in [`docs/worklog/`](worklog/).
