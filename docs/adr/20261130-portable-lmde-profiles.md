# Portable workstation policy and LMDE provisioning profiles

Date: 2026-11-30

## Context

The clean LMDE 7 installation on an early-2014 MacBook Air showed that the
shared workflow can be useful on 8 GiB hardware without provisioning every
language runtime, native SDK, or virtualization tool. Copying a fixed 130%
text scale from the ThinkPad made the smaller display uncomfortable. The
MacBook lacks a Print key; the common region-capture chord works. Fedora Asahi
KDE already demonstrated a preferable Caps-as-Ctrl option that Debian's older
XKB rules do not support. A package-managed 1Password Deb822 source also
exposed a false negative in our legacy-only source check.

## Decision

- Keep the default LMDE `full` profile compatible with prior section choices.
  Add `lightweight`, which installs a subset of APT packages and the core Mise
  tools Neovim, Yazi and Just, without Docker, VS Code, Überzug++, or the full
  language/cloud/embedded toolchain by default. Both profiles share dotfiles,
  Flatpak applications, Brave, 1Password, Fcitx/Mozc, fonts, desktop and shell
  settings. Explicit `--only` chooses sections; the selected profile governs
  contents and drift checks. Neither profile removes already-installed tools.
- Keep Just in native package management on Fedora/macOS and add it to the
  LMDE Mise set. Keep Codex installation a documented official per-user step,
  separate from credentials and from the bootstrap.
- Prefer `caps:ctrl_shifted_capslock` wherever native XKB rules advertise it;
  fall back to `caps:ctrl_modifier` otherwise. Detect on each apply/check in
  Cinnamon and KDE, remove conflicting Caps options, retain unrelated options,
  and report the fallback without treating it as drift. No system XKB patches,
  unstable packages, or remapping daemon. macOS remains a separate native
  keyboard environment; no claim of Shift+Caps parity there.
- Super+Shift+S is the primary portable region capture shortcut. Retain Print
  on Cinnamon where a physical key exists. Keep Super+Space for launchers and
  Super+V for Cinnamon CopyQ. Text scaling remains local: do not capture or
  reset it. Other existing shared Cinnamon settings remain managed.
- Accept one active official 1Password source in the two known filenames.
  Prefer Deb822 for new setups, preserve a valid package-owned file, safely
  comment out a validated duplicate legacy entry, and refuse ambiguous or
  conflicting active entries. Keep the pinned download fingerprint, debsig
  policy and persistent Yama protections. Do not overwrite disabled sources
  automatically. No scanning of unrelated APT source filenames in this change.
- Keep disk encryption and weekly TRIM. Record storage latency observations
  without turning workstation provisioning into hardware optimization. Backup
  and real usability checks matter more than synthetic benchmark scores.

## Consequences

The lightweight profile is additive, not a package-removal or migration tool.
A profile switch does not reset local scale or remove Docker. Existing users
can use targeted keyboard operations rather than restoring a whole desktop.
When XKB updates add native support, rerun the appropriate desktop script.
Native support is determined by installed rules, not a distribution name.
Offline tests cover the policy and source formats; package-manager and live
session validation on actual machines remains necessary. See the dated
[MacBook Air worklog](../worklog/20261130-macbook-air-lmde7.md).

## 2026-12-01 amendment

Require Pika Backup in both profiles and manage the Slack and Discord
Flatpaks in `full`. On a lightweight machine, prefer the web clients and
keep the desktop clients optional for notifications, calls, or sharing if
needed. Apply the same manifest to install and check modes. Existing apps
and their data are preserved when switching profiles.
