#!/usr/bin/env bash
# Install the pinned upstream revision; no startup-time networking.
set -euo pipefail
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
check=false
if [[ ${1:-} == --check ]]; then check=true; shift; fi
if (( $# > 1 )); then
  echo "Usage: $0 [--check] [FULL_UPSTREAM_COMMIT_SHA]" >&2
  exit 2
fi
revision=${1:-$(cat "$script_dir/../manifests/blesh-version.txt")}
if [[ ! $revision =~ ^[0-9a-f]{40}$ ]]; then
  echo 'Invalid ble.sh revision' >&2
  exit 2
fi
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
install_dir="$XDG_DATA_HOME/blesh"
marker="$install_dir/.workstation-revision"
if [[ -s "$install_dir/ble.sh" && -r "$marker" && $(cat "$marker") == "$revision" ]]; then
  printf 'ble.sh revision %s already installed\n' "$revision"
  exit 0
fi
if [[ $check == true ]]; then
  printf 'ble.sh revision %s not verified; run installer\n' "$revision" >&2
  exit 1
fi
make_cmd="make"
if command -v gmake >/dev/null 2>&1; then make_cmd=gmake; fi
for tool in git "$make_cmd" gawk; do command -v "$tool" >/dev/null || { echo "Missing: $tool" >&2; exit 1; }; done
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
git clone --no-checkout https://github.com/akinomyoga/ble.sh.git "$tmp/source"
git -C "$tmp/source" checkout --detach "$revision"
git -C "$tmp/source" submodule update --init --recursive
# Invalidate the receipt before modifying the installation.
rm -f -- "$marker"
"$make_cmd" -C "$tmp/source" install
test -s "$install_dir/ble.sh"
printf '%s\n' "$revision" > "$marker"
printf 'Installed ble.sh revision %s\n' "$revision"
