# Embedded installer follow-through — 2026-12-10

## Changes

- Optional signed EIM CLI installer and check mode.
- Align LMDE full and Fedora embedded native package manifests with upstream
  AtomVM and Nerves prerequisites; add Fedora custom system package candidate.
- Use system Python for distribution-managed modules and add dependency checks.
- Extend advisory embedded doctor and regression coverage.

References: [EIM installation](https://docs.espressif.com/projects/idf-im-ui/en/latest/),
[Nerves installation](https://nerves.hexdocs.pm/installation.html),
[custom systems](https://nerves.hexdocs.pm/building-systems.html),
[AtomVM beta build instructions](https://doc.atomvm.org/v0.7.0-beta.0/build-instructions.html).

## LMDE regression feedback

The user applied the patch cleanly on the ThinkPad and ran the EIM, Nerves
inventory and doctor regression tests successfully. The first lint run checked
55 tracked scripts; staging the new scripts exposed SC2015 in the installer
and SC2218/SC2317 in the tests. The conditional is now explicit and the
static-analysis exceptions are limited to intentional test mocks. The repeated
full lint run with the new scripts staged passed (59 shell scripts).

## LMDE live verification (ThinkPad, x86-64)

- EIM 0.23.3 was preserved by the installer and passed `--check`.
  `eim list` reported ESP-IDF v5.5.4 selected and healthy. Fresh EIM
  installation and signed repository setup were not exercised.
- The full APT manifest (110 managed packages) installed successfully and
  the subsequent read-only check passed. APT also updated ImageMagick as
  part of the normal managed-package operation, without a full upgrade.
- Custom Nerves dependency installation and `--check` passed; 29 new
  packages used 38.4 MB. System Python 3.13.5 imported the required modules.
- `dotfiles-doctor --embedded --verbose` reported zero required failures
  and zero advisory warnings. All 14 embedded CLI checks, active dialout
  membership, Nerves Bootstrap availability and EIM SDK inventory passed.
  The active Elixir was 1.20.3-otp-29 and the host page size was 4096 bytes.
  ESP-IDF was not active, as expected outside an ESP32 project.
- APT noted that the existing EIM repository does not offer i386 packages.
  Native `dpkg --print-architecture` returned amd64. New repository files
  now restrict APT to the native amd64 or arm64 architecture; existing
  repository files remain untouched. The fresh install path still needs
  live verification; offline tests cover both architectures and reject i386.

## Acceptance still pending

- [x] LMDE managed APT restore/check and custom Nerves dependencies/check.
- [x] LMDE existing EIM preservation/check and embedded doctor.
- [ ] Repeat LMDE apply runs and verify Fedora Asahi apply/check.
- [ ] Fresh EIM installation on a suitable clean host; inspect signed
  package source and repeat the installer/check.
- [ ] Build native AtomVM and S3/C5 firmware with project-selected SDK.
- [ ] Generate RPi4 Nerves firmware with compatible project OTP.
- [ ] Install/check custom system dependencies on Fedora Asahi.
- [ ] Build a full custom Nerves system on both hosts.
- [ ] Deploy to explicitly selected spare hardware; never flash in provisioning.

The Fedora package mapping is a candidate, not a verified live installation.
No live package manager or hardware operations were performed in the editing
environment. See the Linux embedded development guide for commands.
