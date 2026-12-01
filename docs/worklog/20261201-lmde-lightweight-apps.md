# LMDE lightweight application review

Date: 2026-12-01 (JST)

Both LMDE profiles currently install and check the same system Flatpak
manifest for Slack, Discord and Pika Backup. Both provision Brave through
the desktop section. A read-only inventory on the ThinkPad running LMDE 7
found all three Flatpaks and both Brave and Chrome installed. The MacBook
Air's [previous smoke test](20261130-macbook-air-lmde7.md) found all three
Flatpaks installed and Brave missing at the time of that check.

The LMDE profile regression script passed. No browser versus desktop client
comparison was run on the 8 GiB MacBook Air. The proposed trial is to use
Slack and Discord in the browser already in use, then check notifications
after idle and suspend, calls, screen sharing and responsiveness during
normal development work. If the web apps cover those workflows, the
lightweight manifest can require Pika Backup alone and let users retain or
install either chat client as needed. This review made no package, profile
or browser settings changes.

Slack lists Chrome for browser huddles on Linux, so use Chrome for the
trial if vendor-supported huddles are required. Google's Chrome performance
guide lists Energy Saver for Windows, macOS and Chromebooks, so it is not
part of the LMDE proposal.

- [Use huddles in Slack](https://slack.com/help/articles/4402059015315-Use-huddles-in-Slack)
- [Personalize Chrome performance](https://support.google.com/chrome/answer/12929150)

## Profile revision

The lightweight Flatpak manifest now contains only Pika Backup. Both
profiles use their selected manifest in restore and check modes. Existing
chat clients and their data are preserved. The LMDE setup guide documents
using the web clients and installing either desktop client individually.

Read-only `--only flatpak --check` runs on the ThinkPad passed for both
profiles. The lightweight check reported one managed Flatpak and the full
check reported three. The profile regression passed with simulated package
installs and missing-package checks. Installer lint passed for 55 tracked
shell scripts. The MacBook Air browser trial remains pending.
