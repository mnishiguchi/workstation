#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export XKB_RULES_FILE="$tmp/evdev.lst"
# shellcheck source=lib/xkb-caps.sh
source "$repo/lib/xkb-caps.sh"
printf 'caps:ctrl_modifier legacy\n' > "$XKB_RULES_FILE"
[[ $(xkb_caps_option) == caps:ctrl_modifier ]]
printf 'caps:ctrl_shifted_capslock preferred\n' >> "$XKB_RULES_FILE"
[[ $(xkb_caps_option) == caps:ctrl_shifted_capslock ]]
[[ $(xkb_merge_caps 'compose:ralt,caps:ctrl_modifier,terminate:ctrl_alt_bksp' caps:ctrl_shifted_capslock) == compose:ralt,terminate:ctrl_alt_bksp,caps:ctrl_shifted_capslock ]]
[[ $(xkb_merge_caps 'ctrl:nocaps,compose:ralt' caps:ctrl_modifier) == compose:ralt,caps:ctrl_modifier ]]
[[ $(xkb_gvariant_csv "['compose:ralt', 'caps:ctrl_modifier']") == compose:ralt,caps:ctrl_modifier ]]
[[ $(xkb_csv_gvariant 'compose:ralt,caps:ctrl_modifier') == "['compose:ralt', 'caps:ctrl_modifier']" ]]
[[ -z $(xkb_gvariant_csv '@as []') ]]
if xkb_gvariant_csv 'not an array'; then exit 1; fi
# Exercise Cinnamon's actual check, restore and local-key preservation logic.
(
  # shellcheck source=lm-desktop-settings.sh
  source "$repo/lm-desktop-settings.sh"
  mock_xkb="['compose:ralt', 'caps:ctrl_modifier']"
  gsettings() {
    case "$1" in
      list-schemas) printf '%s\n' org.cinnamon ;;
      get) printf '%s\n' "$mock_xkb" ;;
      set) mock_xkb="$4" ;;
      *) return 2 ;;
    esac
  }
  dconf() {
    case "$1" in
      read) : ;;
      dump)
        case "$2" in
          */desktop/interface/) printf '[/]\ntext-scaling-factor=%s\n' "$mock_scaling" ;;
          */desktop/input-sources/) printf '[/]\nxkb-options=%s\nsources=[]\n' "$mock_xkb" ;;
        esac ;;
      list)
        case "$2" in
          */desktop/interface/) printf 'text-scaling-factor\ngtk-theme\n' ;;
          */desktop/input-sources/) printf 'xkb-options\nsources\n' ;;
          *) return 2 ;;
        esac ;;
      reset) printf '%s ' "$@" >> "$tmp/resets"; printf '\n' >> "$tmp/resets" ;;
      *) return 2 ;;
    esac
  }
  if main check-caps; then exit 1; fi
  [[ "$DRIFT" == 1 && "$mock_xkb" == "['compose:ralt', 'caps:ctrl_modifier']" ]]
  if [[ $EUID -ne 0 ]]; then
    main apply-caps
    [[ "$mock_xkb" == "['compose:ralt', 'caps:ctrl_shifted_capslock']" ]]
    DRIFT=0
    main check-caps
  fi
  mock_scaling=1.0
  capture_cinnamon_to "$tmp/unscaled"
  mock_scaling=1.3
  capture_cinnamon_to "$tmp/scaled"
  cmp "$tmp/unscaled" "$tmp/scaled"
  if grep -E 'desktop/interface|text-scaling-factor|xkb-options' "$tmp/scaled"; then exit 1; fi
  grep -Fx 'sources=[]' "$tmp/scaled"
  reset_managed_cinnamon
  if grep -E 'text-scaling-factor|xkb-options|reset -f /org/cinnamon/desktop/(interface|input-sources)/' "$tmp/resets"; then exit 1; fi
  grep -F 'reset /org/cinnamon/desktop/interface/gtk-theme' "$tmp/resets"
  grep -F 'reset /org/cinnamon/desktop/input-sources/sources' "$tmp/resets"
)
if grep -E '^(text-scaling-factor|xkb-options)=' "$repo/manifests/desktop/cinnamon.dconf"; then exit 1; fi
grep -Fx "binding=['Print', '<Super><Shift>s']" "$repo/manifests/desktop/cinnamon.dconf"
: > "$XKB_RULES_FILE"
if xkb_caps_option; then exit 1; fi
echo 'XKB policy regression checks passed.'
