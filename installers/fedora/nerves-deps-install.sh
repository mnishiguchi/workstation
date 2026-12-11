#!/usr/bin/env bash
# Install Fedora system dependencies for Nerves development.
set -Eeuo pipefail
IFS=$'\n\t'

readonly -a PACKAGES=(
  autoconf
  automake
  bc
  binutils
  cmake
  cpio
  curl
  cvs
  diffutils
  file
  findutils
  gcc
  gcc-c++
  gawk
  git
  gzip
  jq
  make
  mercurial
  ncurses-devel
  openssl-devel
  patch
  pkgconf-pkg-config
  python3
  python3-aiohttp
  python3-flake8
  python3-ijson
  python3-nose2
  python3-pexpect
  python3-pip
  python3-requests
  rsync
  squashfs-tools
  subversion
  tar
  unzip
  wget
  which
)

say() { printf '\n\033[34m%s\033[0m\n' "$*"; }
ok() { printf ' \033[32m✔ %s\033[0m\n' "$*"; }
fail() {
  printf ' \033[31m✖ %s\033[0m\n' "$*" >&2
  exit 1
}

require_command() {
  command -v "$1" >/dev/null 2>&1 || fail "$1 is required"
}

validate_host() {
  [[ "$(uname -s)" == Linux ]] || fail "Linux is required"
  case "$(uname -m)" in
  x86_64 | aarch64 | arm64) ;;
  *) fail "Nerves systems builds require an x86_64 or aarch64 Linux host" ;;
  esac
}

verify_python_dependencies() {
  /usr/bin/python3 - <<'PY'
import importlib

for module in ("aiohttp", "flake8", "ijson", "nose2", "pexpect", "pip", "requests"):
    importlib.import_module(module)
PY
}

check_packages() {
  local -a missing=()
  local package
  for package in "${PACKAGES[@]}"; do
    # Match DNF's capability resolution (e.g. wget provided by wget2-wget).
    if ! rpm -q --quiet --whatprovides "$package"; then
      missing+=("$package")
    fi
  done
  if ((${#missing[@]})); then fail "missing packages: ${missing[*]}"; fi
}

main() {
  local check=false
  case "$#:${1:-}" in
    0:) ;;
    1:--check) check=true ;;
    1:-h | 1:--help) printf '%s\n' 'Usage: nerves-deps-install.sh [--check]'; return ;;
    *) fail "usage: nerves-deps-install.sh [--check]" ;;
  esac
  [[ $EUID -ne 0 ]] || fail "run as your normal user, not with sudo"
  validate_host
  if [[ "$check" == true ]]; then
    require_command rpm
    check_packages
    verify_python_dependencies || fail 'system Python imports failed'
    ok 'Nerves system dependencies are ready'
    return
  fi
  require_command sudo
  require_command dnf

  say "Installing Nerves system dependencies"
  sudo dnf install --assumeyes "${PACKAGES[@]}"
  ok "Nerves system packages installed"

  say "Verifying Python dependencies"
  verify_python_dependencies || fail "one or more Python dependencies cannot be imported"
  ok "Python dependencies verified"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
