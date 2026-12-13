# Temporary-file cleanup utility

On LMDE 7, a Nerves firmware artifact test using a fresh cache under
`/tmp` failed with `:enospc`. The 16 GiB tmpfs was full; the home filesystem
still had 376 GB available. Running the existing
`systemd-tmpfiles-clean.service` recovered about 1.9 GiB, and retrying
with a disk-backed cache under home succeeded.

Add an opt-in Linux utility for the native timer, without changing retention
rules or adding a cleanup daemon. The default action reports status.
Hourly, daily and weekly schedules use a named systemd drop-in; reset removes
only the generated drop-in. The installer only manages the user command link.

The schedule uses systemctl edit --stdin (systemd 256+, see
[systemctl](https://www.freedesktop.org/software/systemd/man/256/systemctl.html)).
The regression suite mocks systemctl, sudo and disk usage so it cannot change
the live machine. Bash syntax and the focused mocked regression passed in a
Linux container. Actual scheduling on LMDE and Fedora Asahi and full repository
CI remain to be verified after applying the change.

## LMDE live findings (2026-12-14)

The initial patch applied cleanly on the ThinkPad. The focused cleanup,
platform and argument regression tests passed. Installation linked the
command; `tmp-cleanup hourly` installed the managed timer drop-in and
reported the next hourly calendar trigger. `now` ran but did not reduce
/tmp usage (14 GiB used of 16 GiB).

The active `/etc/tmpfiles.d/tmp.conf` contains `D /tmp 1777 root root -`.
The dash disables age-based cleanup. Increasing the timer frequency alone
cannot reclaim data from that rule. Disk inspection identified a 13 GiB
`/tmp/hello_nerves_espnow_system` directory. After cleanup, usage was 123 MiB
(1%).

Extend the utility to show the retention rule, manage its age separately
from the timer, preview eligible cleanup, and report large entries. Preserve
existing local tmp.conf content and keep an original and last-applied
snapshot for reset and drift detection. If using a vendor tmp.conf, use a
same-name local override, not a second conflicting rule. Avoid unconditional
cleanup or changing unrelated paths. Use disk-backed caches for large builds.

The revised Bash syntax and focused mocked regression passed in a Linux
container (systemd 257 installed, no live system changes). The new tests
cover local and vendor rules, repeated changes, reset, disabled retention,
independent edits, conflicts, symlinks and dry-run delegation. The revised
retention operation, full CI and Fedora Asahi remain to be verified on the
actual machines.

## Fedora Asahi configuration inspection (2026-12-14)

On Fedora Asahi with systemd 262 (262.1-1.fc45), installation, timer
inspection and usage reporting succeeded. Unprivileged configuration
inspection failed because `/usr/lib/tmpfiles.d/audit.conf` was not readable.
The same native command under sudo succeeded and showed
`q /tmp 1777 root root 10d`. No changes to audit configuration are needed.

Retry the native read with sudo only when the unprivileged read fails;
discard any partial output from the failed read. The mocked regression
covers the normal unprivileged path, privileged retry, and failure of both
reads. Live verification of the revised command and Fedora timer and
retention changes remain pending.
