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

# Both modes use the selected Flatpak manifest, including with --only flatpak.
# The sudo stub below records install calls instead of invoking flatpak.
# shellcheck disable=SC2032
flatpak() {
  [[ "$1" == info && "$2" == --system ]]
  printf '%s\n' "$3" >> "$tmp/flatpak-check"
  [[ "$3" == org.gnome.World.PikaBackup && "$pika_installed" == true ]]
}
sudo() {
  local IFS=' '
  [[ "$1" == flatpak ]] || return 1
  printf '%s\n' "$*" >> "$tmp/flatpak-install"
}

pika_installed=true
parse_args --profile lightweight --only flatpak --check
[[ "$APT_MANIFEST" == "$LIGHTWEIGHT_APT_MANIFEST" ]]
run_sections
[[ "$CHECK_DRIFT" == 0 ]]
printf '%s\n' org.gnome.World.PikaBackup > "$tmp/expected"
cmp "$tmp/flatpak-check" "$tmp/expected"

pika_installed=false
run_sections
[[ "$CHECK_DRIFT" == 1 ]]

pika_installed=true
CHECK_DRIFT=0
: > "$tmp/flatpak-check"
parse_args --profile full --only flatpak --check
[[ "$APT_MANIFEST" == "$FULL_APT_MANIFEST" ]]
run_sections
[[ "$CHECK_DRIFT" == 1 ]]
printf '%s\n' com.discordapp.Discord com.slack.Slack org.gnome.World.PikaBackup > "$tmp/expected"
cmp "$tmp/flatpak-check" "$tmp/expected"

CHECK=false
for profile in lightweight full; do
  : > "$tmp/flatpak-install"
  parse_args --profile "$profile" --only flatpak
  run_sections
  {
    echo 'flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo'
    if [[ "$profile" == full ]]; then
      echo 'flatpak install --system --noninteractive --assumeyes --or-update flathub com.discordapp.Discord'
      echo 'flatpak install --system --noninteractive --assumeyes --or-update flathub com.slack.Slack'
    fi
    echo 'flatpak install --system --noninteractive --assumeyes --or-update flathub org.gnome.World.PikaBackup'
  } > "$tmp/expected"
  cmp "$tmp/flatpak-install" "$tmp/expected"
done

echo 'LMDE profile regression checks passed.'
