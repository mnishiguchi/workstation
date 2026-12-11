#!/usr/bin/env bash
# Install the official Espressif CLI without installing or selecting an SDK.
set -Eeuo pipefail
IFS=$'\n\t'
readonly KEY_FINGERPRINT=06E9A6C0325E124198C685F18B1F38BDC9383E1D
readonly EIM_URL=https://dl.espressif.com/dl/eim

fail() { printf 'Error: %s\n' "$*" >&2; exit 1; }
usage() {
  printf '%s\n' 'Usage: eim-install.sh [--check]' \
    'Install EIM CLI from a signed Espressif APT or DNF repository.' \
    'An existing working eim is preserved; SDKs are never installed.'
}

check_destination() {
  local source=$1 destination=$2
  if [[ -L "$destination" ]]; then
    fail "refusing symlink: $destination"
  elif [[ -e "$destination" ]]; then
    if [[ ! -f "$destination" ]] || ! cmp -s "$source" "$destination"; then
      fail "existing file differs: $destination; review it manually"
    fi
  fi
}

install_if_missing() {
  local source=$1 destination=$2
  check_destination "$source" "$destination"
  if [[ ! -e "$destination" ]]; then
    sudo install -D -m 0644 "$source" "$destination"
  fi
}

verify_key() {
  local fingerprints
  fingerprints=$(gpg --batch --show-keys --with-colons "$1" |
    awk -F: '$1 == "pub" { primary=1; next } $1 == "fpr" && primary { print $10; primary=0 }') ||
    fail 'cannot inspect Espressif signing key'
  [[ "$fingerprints" == "$KEY_FINGERPRINT" ]] || fail 'unexpected Espressif signing key'
}

check_other_repos() {
  local expected=$1 file
  shift
  for file in "$@"; do
    [[ -f "$file" && "$file" != "$expected" ]] || continue
    if grep -qF "$EIM_URL" "$file"; then
      fail "existing Espressif repository in $file; review it manually"
    fi
  done
}

install_apt() {
  local tmp=$1 key=/etc/apt/keyrings/eim.gpg repo=/etc/apt/sources.list.d/espressif.sources
  local architecture
  architecture=$(dpkg --print-architecture) || fail 'cannot determine native APT architecture'
  case "$architecture" in
    amd64 | arm64) ;;
    *) fail "unsupported APT architecture: $architecture" ;;
  esac
  check_other_repos "$repo" /etc/apt/sources.list /etc/apt/sources.list.d/*.list /etc/apt/sources.list.d/*.sources
  curl -fsSL "$EIM_URL/eim.gpg" -o "$tmp/key"
  verify_key "$tmp/key"
  cat > "$tmp/repo" <<REPO
Types: deb
URIs: https://dl.espressif.com/dl/eim/apt/
Suites: stable
Components: main
Architectures: $architecture
Signed-By: /etc/apt/keyrings/eim.gpg
REPO
  check_destination "$tmp/repo" "$repo"
  check_destination "$tmp/key" "$key"
  install_if_missing "$tmp/key" "$key"
  install_if_missing "$tmp/repo" "$repo"
  sudo apt-get update
  sudo apt-get install --yes eim-cli
}

install_dnf() {
  local tmp=$1 key=/etc/pki/rpm-gpg/RPM-GPG-KEY-espressif-eim repo=/etc/yum.repos.d/espressif-eim.repo
  check_other_repos "$repo" /etc/yum.repos.d/*.repo
  curl -fsSL "$EIM_URL/eim.asc" -o "$tmp/key"
  verify_key "$tmp/key"
  cat > "$tmp/repo" <<'REPO'
[eim]
name=ESP-IDF Installation Manager
baseurl=https://dl.espressif.com/dl/eim/rpm/$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-espressif-eim
REPO
  check_destination "$tmp/repo" "$repo"
  check_destination "$tmp/key" "$key"
  install_if_missing "$tmp/key" "$key"
  install_if_missing "$tmp/repo" "$repo"
  sudo dnf install --assumeyes eim-cli
}

main() {
  local check=false manager tool tmp
  case "$#:${1:-}" in
    0:) ;;
    1:--check) check=true ;;
    1:-h | 1:--help) usage; return ;;
    *) usage >&2; exit 2 ;;
  esac
  [[ "$(uname -s)" == Linux ]] || fail 'Linux is required'
  case "$(uname -m)" in x86_64 | aarch64) ;; *) fail 'unsupported architecture' ;; esac
  [[ $EUID -ne 0 ]] || fail 'run as your normal user, not with sudo'
  if command -v eim >/dev/null 2>&1; then
    eim --version || fail 'existing EIM failed its version check; review PATH'
    return
  fi
  [[ "$check" == false ]] || fail 'EIM is not available on PATH'
  # shellcheck disable=SC1091
  . /etc/os-release
  case " ${ID:-} ${ID_LIKE:-} " in
    *' fedora '*) manager=dnf ;;
    *' debian '* | *' ubuntu '*) manager=apt ;;
    *) fail 'unsupported Linux distribution' ;;
  esac
  for tool in sudo curl gpg cmp awk grep; do
    command -v "$tool" >/dev/null 2>&1 || fail "$tool is required"
  done
  if [[ "$manager" == apt ]]; then
    command -v apt-get >/dev/null || fail 'apt-get is required'
    command -v dpkg >/dev/null || fail 'dpkg is required'
  else
    command -v dnf >/dev/null || fail 'dnf is required'
  fi
  tmp=$(mktemp -d)
  # Expand the path now; the local variable is out of scope when EXIT runs.
  trap 'rm -rf -- '"$(printf '%q' "$tmp")" EXIT
  if [[ "$manager" == apt ]]; then install_apt "$tmp"; else install_dnf "$tmp"; fi
  hash -r
  command -v eim >/dev/null || fail 'EIM executable not found after installation'
  eim --version
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
