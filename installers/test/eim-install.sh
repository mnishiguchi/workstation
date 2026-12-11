#!/usr/bin/env bash
# Offline tests; never invoke real sudo, package managers or network.
# Real functions are sourced at runtime, then deliberately replaced by mocks.
# ShellCheck cannot see the sourced definitions or their indirect mock calls.
# shellcheck disable=SC2218,SC2317,SC2329
set -Eeuo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
# shellcheck source=/dev/null
source "$root/eim-install.sh"
scratch=$(mktemp -d)
trap 'rm -rf -- "$scratch"' EXIT
printf '%s\n' candidate > "$scratch/source"
check_destination "$scratch/source" "$scratch/missing"
cp "$scratch/source" "$scratch/same"
check_destination "$scratch/source" "$scratch/same"
printf '%s\n' different > "$scratch/different"
if (check_destination "$scratch/source" "$scratch/different"); then exit 1; fi
ln -s "$scratch/same" "$scratch/link"
if (check_destination "$scratch/source" "$scratch/link"); then exit 1; fi
sudo() { printf '%s\n' "$*" >> "$scratch/sudo"; }
install_if_missing "$scratch/source" "$scratch/same"
[[ ! -e "$scratch/sudo" ]]
install_if_missing "$scratch/source" "$scratch/missing"
[[ -s "$scratch/sudo" ]]
gpg() { printf 'pub:::::::::\nfpr:::::::::%s:\n' "$KEY_FINGERPRINT"; }
verify_key "$scratch/source"
gpg() { printf 'pub:::::::::\nfpr:::::::::BAD:\n'; }
if (verify_key "$scratch/source"); then exit 1; fi
printf '%s\n' "$EIM_URL/apt/" > "$scratch/legacy"
if (check_other_repos "$scratch/new" "$scratch/legacy"); then exit 1; fi
check_other_repos "$scratch/legacy" "$scratch/legacy"
# Exercise generated APT and DNF definitions and command selection offline.
check_other_repos() { :; }
check_destination() { :; }
install_if_missing() { :; }
curl() { printf 'mock key' > "$4"; }
gpg() { printf 'pub:::::::::\nfpr:::::::::%s:\n' "$KEY_FINGERPRINT"; }
dpkg() { [[ "$1" == --print-architecture ]] && printf '%s\n' "${TEST_ARCH:-amd64}"; }
install_apt "$scratch"
grep -Fx 'Architectures: amd64' "$scratch/repo"
grep -Fx 'Signed-By: /etc/apt/keyrings/eim.gpg' "$scratch/repo"
TEST_ARCH=arm64 install_apt "$scratch"
grep -Fx 'Architectures: arm64' "$scratch/repo"
if (TEST_ARCH=i386 install_apt "$scratch"); then exit 1; fi
install_dnf "$scratch"
grep -Fx 'gpgcheck=1' "$scratch/repo"
grep -Fx 'repo_gpgcheck=1' "$scratch/repo"
# IFS includes newline/tab, so record the first command separately instead.
grep -Fx 'apt-get' "$scratch/sudo" >/dev/null
grep -Fx 'dnf' "$scratch/sudo" >/dev/null
printf '%s\n' 'EIM installer regression checks passed.'
