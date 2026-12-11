#!/usr/bin/env bash
# Test package inventory without calling a package manager or requiring root.
set -Eeuo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
for platform in debian fedora; do
  (
    # shellcheck source=/dev/null
    source "$root/$platform/nerves-deps-install.sh"
    # Called indirectly by check_packages in the dynamically sourced installer.
    # shellcheck disable=SC2317,SC2329
    dpkg-query() {
      if [[ "${MISSING:-}" == "$3" ]]; then return 1; fi
      printf 'install ok installed'
    }
    # shellcheck disable=SC2317,SC2329
    rpm() {
      [[ "$1" == -q && "$2" == --quiet && "$3" == --whatprovides ]] || return 2
      [[ "${MISSING:-}" != "$4" ]]
    }
    check_packages
    # Missing-package check must fail, without attempting any install.
    if (MISSING=python3-pip check_packages); then exit 1; fi
  )
done
printf '%s\n' 'Nerves dependency inventory regression checks passed.'
