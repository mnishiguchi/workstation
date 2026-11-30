#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
# shellcheck source=lm-bootstrap.sh
source "$repo/lm-bootstrap.sh"
[[ "$PROFILE" == full ]]
section_enabled docker
parse_args --profile lightweight
[[ "$PROFILE" == lightweight ]]
if section_enabled docker; then exit 1; fi
section_enabled desktop
section_enabled mise
parse_args --only docker
section_enabled docker
if section_enabled mise; then exit 1; fi
# A lightweight manifest never expands beyond the full APT set.
full_packages=()
light_packages=()
load_manifest "$FULL_APT_MANIFEST" full_packages
load_manifest "$LIGHTWEIGHT_APT_MANIFEST" light_packages
for package in "${light_packages[@]}"; do
  printf '%s\n' "${full_packages[@]}" | grep -Fx "$package" >/dev/null
done
for package in build-essential default-jdk qemu-system-x86; do
  if printf '%s\n' "${light_packages[@]}" | grep -Fx "$package" >/dev/null; then exit 1; fi
done
# Verify the exact tools selected by the profile without downloading anything.
install_mise_cli() { :; }
validate_mise_global_config() { :; }
ensure_mise_fwup_plugin() { printf 'fwup\n' >> "$tmp/actions"; }
check_mise_tools() { printf '%s\n' "$@" >> "$tmp/actions"; }
CHECK=true
section_mise
printf '%s\n' neovim@latest yazi@latest just@latest > "$tmp/expected"
cmp "$tmp/actions" "$tmp/expected"
: > "$tmp/actions"
PROFILE=full
section_mise
grep -Fx fwup "$tmp/actions"
grep -Fx erlang@28 "$tmp/actions"
grep -Fx just@latest "$tmp/actions"
# Restore calls the core install only for lightweight; full retains existing runtimes.
mise_tools_ready() { return 1; }
mise() { printf '%s\n' "$@" >> "$tmp/mise-install"; }
PROFILE=lightweight
install_mise_tools "${CORE_MISE_TOOLS[@]}"
printf '%s\n' use --global --yes neovim@latest yazi@latest just@latest > "$tmp/expected-install"
cmp "$tmp/mise-install" "$tmp/expected-install"
: > "$tmp/mise-install"
PROFILE=full
install_mise_tools "${CORE_MISE_TOOLS[@]}" "${MISE_PREREQUISITE_TOOLS[@]}" "${MISE_TOOLS[@]}"
grep -Fx erlang@28 "$tmp/mise-install"
grep -Fx just@latest "$tmp/mise-install"
# Desktop provisioning respects profile while keeping shared settings.
install_brave() { echo brave >> "$tmp/desktop"; }
install_1password() { echo 1password >> "$tmp/desktop"; }
install_vscode() { echo vscode >> "$tmp/desktop"; }
install_ueberzugpp() { echo ueberzugpp >> "$tmp/desktop"; }
run_script() { printf '%s %s\n' "${1##*/}" "$2" >> "$tmp/desktop"; }
PROFILE=lightweight
section_desktop
if grep -E 'vscode|ueberzugpp' "$tmp/desktop"; then exit 1; fi
grep -Fx 'lm-desktop-settings.sh check' "$tmp/desktop"
grep -Fx 'launcher-actions.sh --check' "$tmp/desktop"
PROFILE=full
section_desktop
grep -Fx vscode "$tmp/desktop"
grep -Fx ueberzugpp "$tmp/desktop"
echo 'LMDE profile regression checks passed.'
