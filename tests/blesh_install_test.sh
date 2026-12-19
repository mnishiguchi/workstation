#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_DATA_HOME="$tmp/data" LOG="$tmp/log"
mkdir -p "$HOME" "$tmp/bin"
export PATH="$tmp/bin:$PATH"
cat > "$tmp/bin/git" <<'SH'
#!/bin/bash
printf 'git %s\n' "$*" >> "$LOG"
SH
cat > "$tmp/bin/gmake" <<'SH'
#!/bin/bash
printf 'make\n' >> "$LOG"
[[ ${FAIL_BUILD:-0} == 0 ]] || exit 1
mkdir -p "$XDG_DATA_HOME/blesh"
printf 'mock ble.sh\n' > "$XDG_DATA_HOME/blesh/ble.sh"
SH
printf '#!/bin/sh\nexit 0\n' > "$tmp/bin/gawk"
chmod +x "$tmp/bin/"*
installer="$root/installers/user/blesh-install.sh"
revision=$(cat "$root/installers/manifests/blesh-version.txt")
if bash "$installer" --check; then exit 1; fi
[[ ! -e "$LOG" && ! -e "$XDG_DATA_HOME" ]]
if bash "$installer" invalid; then exit 1; fi
bash "$installer"
[[ $(cat "$XDG_DATA_HOME/blesh/.workstation-revision") == "$revision" ]]
cp "$LOG" "$tmp/before"
bash "$installer" --check
bash "$installer"
cmp "$LOG" "$tmp/before"
other=0000000000000000000000000000000000000000
if FAIL_BUILD=1 bash "$installer" "$other"; then exit 1; fi
[[ ! -e "$XDG_DATA_HOME/blesh/.workstation-revision" ]]
if bash "$installer" --check; then exit 1; fi
bash "$installer"
bash "$installer" --check
printf 'blesh_install_test: ok\n'
