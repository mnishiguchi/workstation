#!/bin/bash
# Exercise doctor output and status with real managed links and mocked tools.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
scratch=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-doctor.XXXXXX")
trap 'rm -rf -- "$scratch"' EXIT
export HOME="$scratch/home"
export XDG_CONFIG_HOME="$HOME/.config" XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state"
export SHELL=/usr/bin/bash
export TEST_PLATFORM=Linux
unset IDF_PATH
export XDG_CURRENT_DESKTOP=X-Cinnamon
mkdir -p "$HOME" "$scratch/mock"
cat > "$scratch/mock/uname" <<'SH'
#!/bin/sh
case "$1" in -s) echo "$TEST_PLATFORM";; -m) echo "${TEST_ARCH:-test-arch}";; *) echo "$TEST_PLATFORM";; esac
SH
cat > "$scratch/mock/tool" <<'SH'
#!/bin/sh
name=${0##*/}
if [ "$name" = "${BROKEN_TOOL:-}" ]; then
  echo "simulated runtime failure: $name" >&2
  exit 42
fi
if [ "$name" = docker ]; then
  case "$*" in
    --version) echo 'Docker mock version';;
    'compose version') [ "${NO_COMPOSE:-}" != yes ] || exit 42; echo 'Compose mock version';;
    *) echo 'unexpected Docker daemon operation' >&2; exit 99;;
  esac
elif [ "$name" = mix ] && [ "$1" = archive ]; then
  echo '* nerves_bootstrap-1.15.0'
elif [ "$name" = eim ] && [ "$1" = list ]; then
  echo 'v5.5.5 [Finished]'
elif [ "$name" = tmux ] && [ "$1" = show-options ]; then
  if [ "${NO_TMUX:-}" = yes ]; then exit 1; fi
  echo /usr/bin/bash
elif [ "$name" = bash ] && [ "$1" = -n ]; then
  if [ "${BAD_SYNTAX:-}" = yes ]; then echo 'simulated syntax failure' >&2; exit 1; fi
  test -f "$2"
elif [ "$name" = bash ] && [ "$1" != --version ]; then
  exec /bin/bash "$@"
else
  echo "$name mock version"
fi
SH
cat > "$scratch/mock/rofi" <<'SH'
#!/bin/sh
echo 'rofi mock version'
SH
cat > "$scratch/mock/krunner" <<'SH'
#!/bin/sh
echo 'krunner mock version'
SH
cat > "$scratch/mock/dscl" <<'SH'
#!/bin/sh
echo 'UserShell: /opt/homebrew/bin/bash'
SH
cat > "$scratch/mock/dotfiles-macos-snippets-sync" <<'SH'
#!/bin/sh
case "${1:-}" in --verify) exit 0;; esac
exit 2
SH
chmod +x "$scratch/mock/"*
for tool in bash tmux git mise nvim yazi fzf rg eza zoxide just lazygit copyq docker; do
  ln -s tool "$scratch/mock/$tool"
done
# Keep real platform apps and workstation tools out of negative checks.
for utility in basename cat chmod date dirname hostname id ln mkdir mv readlink rm touch; do
  ln -s "$(command -v "$utility")" "$scratch/mock/$utility"
done
export PATH="$scratch/mock"

# Execute through the installed symlink after exercising a real installation.
# No files in the real home directory or repository should be changed.
bash "$root/install.sh" >/dev/null
doctor="$HOME/.local/bin/dotfiles-doctor"
output=$("$doctor" 2>&1)
[[ "$output" == *'OK: Managed links'* && "$output" == *'OK: Terminal launcher'* ]]
[[ "$output" == *'OK: CopyQ clipboard manager'* ]]
[[ "$output" == *'OK: Docker CLI'* && "$output" == *'OK: Docker Compose'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 0'* ]]
[[ "$output" != *'install.sh:'* && "$output" != *'OK: bash:'* ]]
output=$("$doctor" --verbose 2>&1)
[[ "$output" == *'install.sh: ok'* && "$output" == *"OK: bash: $scratch/mock/bash"* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 0'* ]]
output=$("$doctor" -v 2>&1)
[[ "$output" == *'install.sh: ok'* ]]

# Drift is reported with remediation; checking must not repair it.
rm "$HOME/.local/bin/dotfiles-terminal"
status=0
output=$("$doctor" 2>&1) || status=$?
[[ "$status" == 1 && "$output" == *'install.sh: link   '* ]]
[[ "$output" == *'FAIL: Managed links differ. Run ./install.sh'* ]]
[[ "$output" == *'FAIL: Terminal launcher missing or not executable:'* ]]
[[ "$output" == *'Required failures: 2; advisory warnings: 0'* ]]
[[ ! -e "$HOME/.local/bin/dotfiles-terminal" ]]
bash "$root/install.sh" >/dev/null

# An actual installer error must not be misreported as drift.
rm -rf "$XDG_CACHE_HOME"
touch "$XDG_CACHE_HOME"
status=0
output=$("$doctor" 2>&1) || status=$?
[[ "$status" == 1 && "$output" == *'not a directory:'* ]]
[[ "$output" == *'Managed links could not be checked (installer exit 1)'* ]]
[[ "$output" != *'Managed links differ.'* && -f "$XDG_CACHE_HOME" ]]
rm "$XDG_CACHE_HOME"
mkdir "$XDG_CACHE_HOME"

# Optional failures retain advisory semantics and expose the actual error.
output=$(BROKEN_TOOL=eza "$doctor" 2>&1)
[[ "$output" == *'Warning: eza failed its version check (exit 42)'* ]]
[[ "$output" == *'simulated runtime failure: eza'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]
status=0
output=$(BROKEN_TOOL=git "$doctor" 2>&1) || status=$?
[[ "$status" == 1 && "$output" == *'FAIL: git failed its version check (exit 42)'* ]]
[[ "$output" == *'simulated runtime failure: git'* ]]
[[ "$output" == *'Required failures: 1; advisory warnings: 0'* ]]
status=0
output=$(BAD_SYNTAX=yes "$doctor" 2>&1) || status=$?
[[ "$status" == 1 && "$output" == *'simulated syntax failure'* ]]
output=$(NO_TMUX=yes "$doctor" 2>&1)
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]

# CopyQ is optional because dotfiles also run in headless sessions.
rm "$scratch/mock/copyq"
output=$("$doctor" 2>&1)
[[ "$output" == *'Warning: CopyQ clipboard manager not found'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]
ln -s tool "$scratch/mock/copyq"

# Docker CLI and plugin are advisory; no daemon is needed.
output=$(NO_COMPOSE=yes "$doctor" 2>&1)
[[ "$output" == *'Warning: Docker Compose plugin unavailable'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]
output=$(BROKEN_TOOL=docker "$doctor" 2>&1)
[[ "$output" == *'Warning: Docker CLI version check failed'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]

# Optional embedded diagnostics do not affect the default doctor or require a device.
for tool in elixir mix fwup rebar3 esptool pio tio mksquashfs lsusb eim cmake make gcc gperf; do
  ln -s tool "$scratch/mock/$tool"
done
rm "$scratch/mock/id"
cat > "$scratch/mock/id" <<'SH'
#!/bin/sh
case "$1" in
  -Gn) echo 'testuser dialout';;
  -un) echo testuser;;
  *) exit 2;;
esac
SH
chmod +x "$scratch/mock/id"
output=$("$doctor" --embedded 2>&1)
[[ "$output" == *'OK: Embedded tool fwup'* && "$output" == *'OK: Active dialout membership'* ]]
[[ "$output" == *'Nerves Bootstrap archive available'* && "$output" == *'v5.5.5 [Finished]'* ]]
[[ "$output" == *'ESP-IDF not active'* && "$output" == *'Required failures: 0; advisory warnings: 0'* ]]
output=$(IDF_PATH="$scratch/missing-sdk" "$doctor" --embedded 2>&1)
[[ "$output" == *'Warning: IDF_PATH is set but the SDK export script is missing.'* ]]
output=$(BROKEN_TOOL=esptool "$doctor" --embedded 2>&1)
[[ "$output" == *'Warning: Embedded tool esptool failed its version check'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]
rm "$scratch/mock/pio"
output=$("$doctor" --embedded 2>&1)
[[ "$output" == *'Warning: Embedded tool missing: pio'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]
output=$("$doctor" 2>&1)
[[ "$output" != *'Embedded tool'* && "$output" == *'Required failures: 0; advisory warnings: 0'* ]]

# KDE uses KRunner rather than treating the absence of Rofi as a problem.
# A PATH shadow must never be reported as Neovim's system clangd.
rm "$scratch/mock/rofi"
ln -s tool "$scratch/mock/clangd"
export XDG_CURRENT_DESKTOP=Plasma:KDE TEST_ARCH=aarch64
output=$(BROKEN_TOOL=clangd "$doctor" --verbose 2>&1)
[[ "$output" == *'OK: Application launcher (KRunner)'* ]]
[[ "$output" != *'Rofi menu unavailable'* ]]
[[ "$output" != *'simulated runtime failure: clangd'* ]]
if /usr/bin/clangd --version >/dev/null 2>&1; then
  [[ "$output" == *'OK: Native clangd: /usr/bin/clangd'* ]]
else
  [[ "$output" == *'Warning: Native clangd unavailable at /usr/bin/clangd'* ]]
fi
export TEST_ARCH=test-arch
rm "$scratch/mock/krunner"
output=$("$doctor" 2>&1)
[[ "$output" == *'Warning: KRunner unavailable on PATH'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 1'* ]]
ln -s tool "$scratch/mock/rofi"
output=$("$doctor" 2>&1)
[[ "$output" == *'OK: Graphical menu (Rofi)'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 0'* ]]

# Check Darwin-specific login-shell branch with the actual installer.
export TEST_PLATFORM=Darwin
bash "$root/install.sh" --force >/dev/null
output=$("$doctor" 2>&1)
[[ "$output" == *'Platform: Darwin / test-arch'* && "$output" == *'OK: Login shell'* && "$output" == *'OK: Spotlight snippets'* ]]
[[ "$output" == *'Required failures: 0; advisory warnings: 0'* ]]
output=$("$doctor" --help)
[[ "$output" == *'--verbose'* ]]
status=0
output=$("$doctor" --unknown 2>&1) || status=$?
[[ "$status" == 2 && "$output" == *'Unknown option: --unknown'* ]]
printf '%s\n' 'doctor_test: ok'
