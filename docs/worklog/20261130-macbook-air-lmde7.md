# MacBook Air LMDE 7 clean installation and workstation follow-up

Date: 2026-11-30 (JST)

## Goal and hardware

Reuse an older laptop as a secondary workstation with familiar tools, native
packages, shared configuration and encryption. The hardware report corrected
the initial 2015 recollection: MacBookAir6,2 (13-inch Early 2014), Intel
Core i5-4260U (2 cores/4 threads), 8 GiB RAM, Intel HD 5000, 1440x900 panel,
APPLE SSD SM0256F (251 GB / 233.8 GiB), Broadcom BCM4360 Wi-Fi. The primary
ThinkPad remains LMDE 7; the Apple Silicon MacBook Pro runs Fedora Asahi/KDE.
The goal is consistent experience, not identical performance or packages.

## Installation and hardware checks

- 2026-11-27: on the ThinkPad, wrote and verified the LMDE 7 Cinnamon ISO
  using the existing USB writer. Old USB was slow (about 4.3 MB/s write);
  download and media authenticity/integrity/byte verification passed.
- 2026-11-29: recorded the old LMDE 6 hardware baseline, encrypted LVM and
  existing Broadcom `wl` driver. Battery reported about 94% of design capacity
  at 193 cycles; this is a snapshot, not a battery-life test.
- Booted live LMDE 7 with Option / EFI Boot. Native Intel graphics and USB
  Ethernet worked; Wi-Fi was initially unavailable. Manual suspend, lid
  close/open and Ethernet ping succeeded in the live session.
- Installed to the internal SSD with automated LVM + LUKS, unencrypted EFI
  and `/boot`, encrypted ext4 root and 7.7 GiB swap. Backup completion was not
  independently established. Keep the clean-install guide's backup requirement.
- APT upgrade installed the 6.12.118+deb13-amd64 kernel and Cinnamon 6.6.9.
  Upgrade was slow, with roughly 24–30% I/O wait and little CPU or swap use.
  `dpkg --audit` was clean; reboot into the new kernel succeeded.
- Installed/verified `linux-headers-amd64` and `broadcom-sta-dkms`. `wl` bound
  BCM4360 after reboot. Wi-Fi scans, connection, ping with USB Ethernet
  disconnected, manual suspend/resume, lid suspend/resume and reboot
  auto-connect succeeded. Long-duration standby, audio/microphone, Bluetooth,
  camera and battery endurance remain untested.

## Shared workstation provisioning

Cloned the unified `workstation` repository via a separate GitHub SSH key,
with a clean checkout. A selective provisioning run (revision `69d8811` at
that point) installed core APT tools, linked dotfiles, switched to Fish and
verified all managed links. Initially installed APT Neovim but removed it in
favor of Mise. Installed Zoxide/LazyGit through APT and Neovim/Yazi/Just
through Mise; fresh Fish made Mise available. Installed FiraCode Nerd Font
using the existing user installer. Docker and specialized development tools
were deliberately omitted. Restored Cinnamon/Fcitx settings and installed the
five workstation power launcher entries; the restore created a local backup.

Final reported `dotfiles-doctor`: required failures 0, advisory warnings 1
(Docker intentionally absent). All managed links, Fish syntax, login shell,
Tmux default shell, Rofi, CopyQ, Git and core CLI checks passed. Mise global
versions observed: Neovim 0.12.6, Yazi 26.9.1, Just 1.59.0. Codex CLI
0.172.0 was found under `~/.local/bin/codex`; service sign-in was not tested.
The ChatGPT desktop package was also reported installed; no new managed
installation policy for that app is inferred here.

`lm-bootstrap.sh --only flatpak` installed the existing system-wide manifest:
Discord 1.0.171, Slack 4.53.280, Pika Backup 0.8.4. Subsequent `--check` passed.
1Password 8.12.48 was installed from its official APT repository. The check
failed only because the package had commented `1password.list` and generated
`1password.sources` with Types deb, URI official amd64, Suites stable,
Components main, Architectures amd64 and the expected Signed-By keyring.
`apt-cache policy 1password` confirmed the official package candidate.
All signing-key file, debsig and Yama checks passed. No local repair was needed.
The new check should recognize this valid state.

## Desktop choices and verification

- Fcitx 4 + Mozc confirmed: running daemon, `run_im fcitx` in `.xinputrc`,
  GTK/QT modules and XMODIFIERS all point to Fcitx. `fcitx-mozc` package
  2.29.5160.102+dfsg-1.4 installed; Japanese conversion manually confirmed.
  `fcitx-remote -n` is unsupported on this version; use the configuration
  window and a real input test instead. State 1 is inactive, not failure.
- Physical keyboard lacks Print. Set Flameshot binding to
  `['Print', '<Super><Shift>s']`; the Super chord was manually confirmed.
  Preserve Print for keyboards that have it. Other launcher/clipboard/terminal
  shortcut smoke tests remain pending.
- Set Cinnamon text scaling to 1.0 (100%); user confirmed improved display.
  ThinkPad's captured 130% is not appropriate for all machines. Keep scaling
  local, not a full snapshot override.
- Current LMDE option `caps:ctrl_modifier` preserves Caps-as-Ctrl behavior.
  Fedora Asahi/KDE demonstrated `caps:ctrl_shifted_capslock` (Shift+Caps toggles
  Caps Lock). MacBook Air installed/candidate `xkb-data 2.42-1`; native
  `evdev.lst` did not list the preferred option. Upstream added it in 2.43
  ([release notes](https://xkeyboard-config.freedesktop.org/blog/2-43-release/)).
  No system patch or unofficial upgrade was applied. Prefer capability-based
  fallback on Linux; verify the ThinkPad separately. Preserve unrelated XKB
  options (the MacBook had `terminate:ctrl_alt_bksp`).

## SSD: investigation closed for provisioning purposes

SMART reported PASSED; zero reallocated/pending/CRC errors, 7382 power-on
hours, about 15.7 TB host writes, 37–42 C during snapshots. Short and extended
self-tests both returned `Aborted by host`; inconclusive, not proof of health
or failure. SATA negotiated 6 Gb/s through the Apple AHCI SSD path. LUKS2
AES-XTS with discard pass-through and weekly `fstrim.timer` active. No
matching storage errors in current boot journal. Raw buffered `hdparm`
reads varied (218.54, 18.58, 72.83 MB/s). Memory-only AES-XTS benchmark about
1471 MiB/s encryption, 1501 MiB/s decryption; bulk cipher throughput alone
unlikely to explain observed stalls. No encryption configuration changed.

Short ext4 fio benchmark: 268/266 MiB/s sequential write/read, 5328 random
4 KiB read IOPS, 8742 random write IOPS, 567 sync write IOPS; a rare 331 ms
random-write completion. Repeated idle tests showed intermittent stalls in
physical disk I/O, even with sufficient memory. Ran manual root TRIM once
(205.5 GiB reported trimmed, not proof of physically erased NAND) with
60-second idle period. SATA power policy already `max_performance`.

| Metric | Before TRIM | After TRIM |
| --- | ---: | ---: |
| Sequential read runs, MiB/s | 111 / 240 / 247 | 194 / 232 / 235 |
| Random 4 KiB read IOPS | 4912 / 4875 / 4779 | 4243 / 4537 / 4289 |
| Sync 4 KiB write IOPS | 544 | 41 |
| Sync latency p99 | 2.97 ms | 438.31 ms |
| Worst sync latency | 365 ms | 1134 ms |

All jobs completed without fio errors; post-TRIM sync job reached its runtime
limit after 14.6 MiB, versus 64 MiB before. Concurrent writes and filesystem
metadata may confound the comparison. A single pre/post comparison cannot
establish that TRIM caused the slowdown. No need to disable encryption,
repeat TRIM or replace the SSD solely for provisioning. Keep regular backups,
revisit latency only if everyday use warrants it. Temporary diagnostic scripts
and raw logs are deliberately not committed (machine-specific and potentially
identifying). Key report timestamps: 19:42 SMART, 19:51 raw benchmark,
20:01 filesystem, 20:05 idle stability, 20:15 TRIM / 20:16 post-TRIM stability.

## Repository follow-up

See [ADR](../adr/20261130-portable-lmde-profiles.md) for profile, keyboard,
scaling, 1Password and native-tool policy. Implement profile checks, preserve
full defaults and add regression coverage. The new patch is not a claim of
live validation. Run the focused tests and validate on the two LMDE machines
and Fedora Asahi (keyboard policy only) before considering rollout complete.

Pending: reboot smoke test of desktop bindings and applets; Slack/Discord and
1Password launch/sign-in and integration; Codex authentication; Pika Backup
configuration plus actual restore test; compare ThinkPad baseline and check
local scaling remains unchanged. No further SSD test is a prerequisite.

### Offline implementation verification

Based on `workstation-20261130-210838.tar.gz`. Passed the new 1Password
source reconciliation, LMDE profile and XKB policy regressions, existing KDE
desktop, Cinnamon keybindings and launcher regressions, and root doctor,
platform and in-place migration tests in a disposable Linux container. The
unprivileged tests ran as a normal test user. All tracked shell scripts were
syntax-checked separately. ShellCheck was unavailable in the container, so
`installers/test/lint.sh` could not complete; run it on the workstation or CI.
No live package installation, graphical session, or privileged desktop
configuration was performed by these tests. The exact lightweight package
subset is an initial policy to validate on the MacBook Air, not a measured
minimal dependency closure. Keep the full profile as the compatibility default.

### Follow-up on the ThinkPad

ShellCheck and syntax validation passed for all 55 tracked shell scripts.
The focused installer, desktop, doctor, platform and migration regressions
also passed on LMDE 7.

Read-only checks on the ThinkPad T14s Gen 4 confirmed that
`check-caps` accepts the native fallback on `xkb-data 2.42-1`
and that the session retains `terminate:ctrl_alt_bksp` and 130% text scaling.
`check-keybindings` reported differences from the shared snapshot.
1Password recognized the official APT source, keyring and debsig files.
Its Yama check reported a runtime value of 0 and no expected persistent
setting in `/etc/sysctl.d/99-yama.conf`.

Both bootstrap profiles verified their APT and Mise package sets and the three
Flatpaks. Both reported 1Password and Cinnamon drift. The full profile also
reported legacy Überzug++ repository configuration. The sandbox constrained
dconf during the bootstrap checks. The focused Cinnamon checks were repeated
with access to the live session. The doctor launched from Bash reported
`nvim` and `just` missing from PATH despite Mise verifying both.
The checks left packages and desktop preferences unchanged. Physical shortcut
tests and profile application on the target hardware remain pending.

### Lightweight smoke test on the MacBook Air

Tested revision `20f1688` on LMDE 7 in Cinnamon/X11. The read-only
`./installers/lm-bootstrap.sh --profile lightweight --check` exited 1 for
drift. It verified the dotfile links, Mise-managed Neovim/Yazi/Just, all three
system Flatpaks, 1Password's official APT source and Yama settings, the Fcitx
profile, the native `caps:ctrl_modifier` fallback, five launcher entries and
the Fish login shell. The default lightweight check skipped Docker. Adding
`--only docker` checked Docker and reported it absent.

- Eight of 47 managed APT packages were absent (`age`, `bat`, `direnv`,
  `gawk`, `ncdu`, `shellcheck`, `shfmt` and `vim`). APT simulated installing
  all eight plus two dependencies (`libsigsegv2` and `vim-runtime`), with zero
  upgrades or removals. The check also reported missing Brave and
  `diff-so-fancy`.
- With access to the live Cinnamon runtime, the main Cinnamon snapshot
  matched. Four applet settings files differed. Calendar and Grouped Window
  List had changes to `keyOpen` and `pinned-apps`, respectively. Multicore
  System Monitor had schema differences, and Sound 150 had schema and value
  differences.
- The focused LMDE profile, Cinnamon keybindings, launcher actions, XKB and
  1Password APT source regressions passed. Syntax checks passed for all 71
  tracked shell scripts. The installer lint wrapper requires ShellCheck,
  which was absent on this host.

The smoke test used check mode and an APT simulation. Package installation,
profile application and physical shortcuts were outside this test.

### Git pager follow-up

The personal Git config pipes diffs through `diff-so-fancy`. With the
command missing, `git diff --cached` failed to display the staged patch.
Ran `installers/user/diff-so-fancy-install.sh` to install version 1.4.14
under `~/.local`, then verified the staged patch displayed in a terminal
using the existing pager configuration.
