# Bash-first migration — 2026-12-19

Rebased onto the 2026-12-19 13:56:52 workstation snapshot, not the current remote HEAD.
Historical ble.sh configuration recovered from commits 089b202, 375e53e and
0459fd2. Retain Fish during the transition. Separate provisioning from runtime.

Passed in container: Bash prompt regression, shell health (Bash), workstation
migration, doctor, Fedora bootstrap mocks, macOS bootstrap mocks, syntax checks
for changed shell scripts, git diff --check. Fish unavailable; macOS real login
probe skipped because container /etc/profile resets HOME; Colima skipped as
root. ShellCheck unavailable. No real ble.sh build or terminal test performed.
