#!/usr/bin/env bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
cleanup=$project_dir/bin/tmp-cleanup
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/config"

fail() {
  printf 'tmp_cleanup_test: %s\n' "$*" >&2
  exit 1
}

cat > "$tmp/bin/uname" <<'MOCK'
#!/bin/sh
printf '%s\n' "${MOCK_PLATFORM:-Linux}"
MOCK

cat > "$tmp/bin/systemctl" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >> "$MOCK_LOG"
case "$1" in
  show)
    if [[ $2 == --property=LoadState ]]; then
      printf '%s\n' "${MOCK_LOAD_STATE:-loaded}"
    else
      printf 'TimersCalendar=mock\n'
    fi
    ;;
  cat|list-timers) printf 'mock timer\n' ;;
  edit)
    [[ $# == 4 && $2 == --drop-in=90-workstation-tmp-cleanup.conf &&
       $3 == --stdin && $4 == systemd-tmpfiles-clean.timer ]]
    [[ ${MOCK_EDIT_FAIL:-0} != 1 ]] || exit 1
    cat > "$MOCK_OVERRIDE"
    ;;
  restart|daemon-reload|start) ;;
  *) exit 2 ;;
esac
MOCK

# Redirect privileged file operations into a scratch directory. Never run
# the real sudo, change a live unit or delete actual temporary files.
cat > "$tmp/bin/sudo" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf 'sudo %s\n' "$*" >> "$MOCK_LOG"
case "$1" in
  sh)
    [[ $# == 5 && $2 == -c && $4 == sh &&
       $5 == /etc/systemd/system/systemd-tmpfiles-clean.timer.d/90-workstation-tmp-cleanup.conf ]]
    sh -c "$3" sh "$MOCK_OVERRIDE"
    ;;
  systemd-tmpfiles) MOCK_PRIVILEGED=1 exec "$@" ;;
  systemctl|du) exec "$@" ;;
  bash)
    [[ $# == 6 && $2 == -s && $3 == -- &&
       $5 == /etc/tmpfiles.d/tmp.conf && $6 == /usr/lib/tmpfiles.d/tmp.conf ]]
    exec bash -s -- "$4" "$MOCK_POLICY" "$MOCK_VENDOR"
    ;;
  rm)
    [[ $# == 3 && $2 == -- &&
       $3 == /etc/systemd/system/systemd-tmpfiles-clean.timer.d/90-workstation-tmp-cleanup.conf ]]
    rm -- "$MOCK_OVERRIDE"
    ;;
  *) exit 2 ;;
esac
MOCK

cat > "$tmp/bin/systemd-tmpfiles" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "tmpfiles $*" >> "$MOCK_LOG"
case "$*" in
  '--cat-config --no-pager')
    if [[ ${MOCK_PROTECTED:-0} == 1 && ${MOCK_PRIVILEGED:-0} != 1 ]]; then
      printf '# /etc/tmpfiles.d/partial.conf\nD /tmp 1777 root root 99d\n'
      printf 'Failed to open audit.conf: Permission denied\n' >&2
      exit 1
    fi
    [[ ${MOCK_READ_FAIL:-0} != 1 ]] || exit 1
    if [[ -e $MOCK_POLICY ]]; then source=$MOCK_POLICY; else source=$MOCK_VENDOR; fi
    printf '# %s\n' "$source"
    cat "$source"
    if [[ ${MOCK_CONFLICT:-0} == 1 ]]; then
      printf '# /etc/tmpfiles.d/other.conf\nD /tmp 1777 root root 2d\n'
    fi
    ;;
  '--clean --dry-run --prefix=/tmp') printf 'mock preview\n' ;;
  *) exit 2 ;;
esac
MOCK

cat > "$tmp/bin/du" <<'MOCK'
#!/bin/sh
printf '1G\t/tmp\n500M\t/tmp/example\n'
MOCK

cat > "$tmp/bin/df" <<'MOCK'
#!/bin/sh
printf 'mock disk usage\n'
MOCK
chmod +x "$tmp/bin/"*
export PATH="$tmp/bin:$PATH"
export MOCK_LOG="$tmp/commands.log"
export MOCK_OVERRIDE="$tmp/config/90-workstation-tmp-cleanup.conf"
touch "$MOCK_LOG"
mkdir -p "$tmp/policy" "$tmp/vendor"
export MOCK_POLICY="$tmp/policy/tmp.conf"
export MOCK_VENDOR="$tmp/vendor/tmp.conf"
printf '# Original local settings\nD  /tmp  1777 root root -\nd /var/tmp 1777 root root 30d\n' > "$MOCK_POLICY"
printf 'q /tmp 1777 root root 10d -\nd /var/tmp 1777 root root 30d\n' > "$MOCK_VENDOR"
cp "$MOCK_POLICY" "$tmp/original-local"


assert_contains() {
  [[ $1 == *"$2"* ]] || fail "expected '$2' in: $1"
}

assert_fails() {
  local expected=$1 status=0 output
  shift
  output=$("$@" 2>&1 </dev/null) || status=$?
  (( status != 0 )) || fail "unexpected success: $*"
  assert_contains "$output" "$expected"
}

# Help and invalid arguments do not contact systemd.
assert_contains "$("$cleanup" --help)" 'Usage:'
assert_fails 'unknown argument' "$cleanup" --bogus
assert_fails 'expected at most one command' "$cleanup" hourly daily
[[ ! -s $MOCK_LOG ]] || fail 'argument parsing contacted systemd'

assert_fails 'requires Linux' env MOCK_PLATFORM=Darwin "$cleanup"
assert_fails 'not available' env MOCK_LOAD_STATE=not-found "$cleanup"
assert_contains "$("$cleanup")" 'Effective schedule'
! grep -q '^sudo ' "$MOCK_LOG" || fail 'inspection invoked sudo'
[[ ! -e $MOCK_OVERRIDE ]] || fail 'inspection wrote an override'

# A protected configuration file must trigger a read-only sudo retry.
: > "$MOCK_LOG"
output=$(MOCK_PROTECTED=1 "$cleanup" age 2>&1)
assert_contains "$output" 'Retrying tmpfiles configuration inspection with sudo.'
assert_contains "$output" 'age-based cleanup is disabled'
[[ $output != *99d* ]] || fail 'partial unprivileged output was used'
grep -Fxq 'sudo systemd-tmpfiles --cat-config --no-pager' "$MOCK_LOG" ||
  fail 'protected inspection did not retry with sudo'
output=$(MOCK_PROTECTED=1 "$cleanup" 2>&1)
assert_contains "$output" 'Effective schedule'
assert_contains "$output" 'age-based cleanup is disabled'
assert_contains "$output" 'Temporary filesystem'
assert_fails 'could not read tmpfiles configuration' env MOCK_PROTECTED=1 MOCK_READ_FAIL=1 "$cleanup" age
cmp "$tmp/original-local" "$MOCK_POLICY" || fail 'inspection changed policy'
[[ ! -e $MOCK_OVERRIDE ]] || fail 'inspection wrote an override'
! grep -Eq '^(start|restart|edit|daemon-reload|sudo (rm|bash|systemctl)) ' "$MOCK_LOG" ||
  fail 'inspection invoked a modifying operation'

printf 'unrelated setting\n' > "$tmp/config/other.conf"
for schedule in hourly daily weekly hourly; do
  "$cleanup" "$schedule" >/dev/null
  expected=$(printf '# Managed by workstation tmp-cleanup\n[Timer]\nOnCalendar=\nOnCalendar=%s\n' "$schedule")
  [[ $(cat "$MOCK_OVERRIDE") == "$expected" ]] || fail "incorrect schedule: $schedule"
done
grep -Fxq 'restart systemd-tmpfiles-clean.timer' "$MOCK_LOG" || fail 'timer was not restarted'

# An edit failure must not restart the timer or replace the previous schedule.
: > "$MOCK_LOG"
status=0
MOCK_EDIT_FAIL=1 "$cleanup" daily >/dev/null 2>&1 || status=$?
(( status != 0 )) || fail 'edit failure was ignored'
! grep -q '^restart ' "$MOCK_LOG" || fail 'restarted after failed edit'
grep -Fxq 'OnCalendar=hourly' "$MOCK_OVERRIDE" || fail 'failed edit changed schedule'

"$cleanup" now >/dev/null
grep -Fxq 'start systemd-tmpfiles-clean.service' "$MOCK_LOG" || fail 'cleanup service was not started'
grep -Fxq 'OnCalendar=hourly' "$MOCK_OVERRIDE" || fail 'now changed schedule'

"$cleanup" reset >/dev/null
[[ ! -e $MOCK_OVERRIDE ]] || fail 'reset did not remove override'
[[ $(cat "$tmp/config/other.conf") == 'unrelated setting' ]] || fail 'reset changed another file'
grep -Fxq 'daemon-reload' "$MOCK_LOG" || fail 'reset did not reload systemd'
: > "$MOCK_LOG"
"$cleanup" reset >/dev/null
! grep -q '^restart ' "$MOCK_LOG" || fail 'reset restarted an unchanged timer'

printf 'custom configuration\n' > "$MOCK_OVERRIDE"
assert_fails 'unmanaged drop-in' "$cleanup" hourly
assert_fails 'unmanaged drop-in' "$cleanup" reset
[[ $(cat "$MOCK_OVERRIDE") == 'custom configuration' ]] || fail 'unmanaged file changed'
rm -- "$MOCK_OVERRIDE"
ln -s "$tmp/config/other.conf" "$MOCK_OVERRIDE"
assert_fails 'could not inspect' "$cleanup" hourly
assert_fails 'could not inspect' "$cleanup" reset
[[ -L $MOCK_OVERRIDE ]] || fail 'symlink was removed'

# Independent retention configuration: inspect without sudo and preserve all
# unrelated rules and spacing. Setting age does not run the cleanup service.
: > "$MOCK_LOG"
assert_contains "$("$cleanup" age)" 'age-based cleanup is disabled'
! grep -q '^sudo ' "$MOCK_LOG" || fail 'age inspection invoked sudo'
for value in 0 0h 1000d -1d tomorrow ''; do
  assert_fails 'age must be' "$cleanup" age "$value"
done
"$cleanup" age 1d >/dev/null
grep -Fxq 'D  /tmp  1777 root root 1d' "$MOCK_POLICY" || fail 'age not changed'
grep -Fxq 'd /var/tmp 1777 root root 30d' "$MOCK_POLICY" || fail 'unrelated rule changed'
"$cleanup" age 6h >/dev/null
grep -Fxq 'D  /tmp  1777 root root 6h' "$MOCK_POLICY" || fail 'age not updated'
"$cleanup" age off >/dev/null
grep -Fxq 'D  /tmp  1777 root root -' "$MOCK_POLICY" || fail 'off did not disable age'
! grep -q '^start ' "$MOCK_LOG" || fail 'age unexpectedly started cleanup'
"$cleanup" age reset >/dev/null
cmp "$tmp/original-local" "$MOCK_POLICY" || fail 'original local config not restored'
"$cleanup" age reset >/dev/null

# Do not overwrite later administrator edits or ambiguous effective rules.
assert_fails 'unsupported or conflicting' env MOCK_CONFLICT=1 "$cleanup" age 1d
cmp "$tmp/original-local" "$MOCK_POLICY"
"$cleanup" age 1d >/dev/null
cp "$MOCK_POLICY" "$tmp/applied"
printf '# administrator edit\n' >> "$MOCK_POLICY"
assert_fails 'changed outside' "$cleanup" age 6h
assert_fails 'changed outside' "$cleanup" age reset
grep -Fxq '# administrator edit' "$MOCK_POLICY" || fail 'administrator edit lost'
cp "$tmp/applied" "$MOCK_POLICY"
"$cleanup" age reset >/dev/null

# Vendor fallback uses a same-name local override and reset removes it.
rm "$MOCK_POLICY"
cp "$MOCK_VENDOR" "$tmp/original-vendor"
"$cleanup" age 1d >/dev/null
grep -Fxq 'q /tmp 1777 root root 1d -' "$MOCK_POLICY" || fail 'vendor override not created'
"$cleanup" age reset >/dev/null
[[ ! -e $MOCK_POLICY ]] || fail 'vendor reset left local override'
cmp "$MOCK_VENDOR" "$tmp/original-vendor" || fail 'vendor config changed'
ln -s "$MOCK_VENDOR" "$MOCK_POLICY"
assert_fails 'refusing symlink' "$cleanup" age 1d
rm "$MOCK_POLICY"

assert_contains "$("$cleanup" preview)" 'mock preview'
grep -Fxq 'tmpfiles --clean --dry-run --prefix=/tmp' "$MOCK_LOG" || fail 'preview was not a dry run'
assert_contains "$("$cleanup" usage)" '/tmp/example'

printf 'tmp_cleanup_test: ok\n'
