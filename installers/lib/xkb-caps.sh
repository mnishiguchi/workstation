#!/usr/bin/env bash
# Prefer the native shifted Caps Lock option; never patch system XKB files.
xkb_caps_option() {
  local rules="${XKB_RULES_FILE:-/usr/share/X11/xkb/rules/evdev.lst}"
  local option
  for option in caps:ctrl_shifted_capslock caps:ctrl_modifier; do
    if [[ -r "$rules" ]] && awk -v option="$option" '$1 == option { found=1 } END { exit !found }' "$rules"; then
      printf '%s\n' "$option"
      return 0
    fi
  done
  printf 'No supported Caps-as-Ctrl option found in %s\n' "$rules" >&2
  return 1
}

# Merge a comma-separated XKB option list, preserving unrelated options/order.
xkb_merge_caps() {
  local current="$1" preferred="$2" option
  local -a options=() result=()
  IFS=, read -r -a options <<<"$current"
  for option in "${options[@]}"; do
    case "$option" in
      ''|caps:*|ctrl:nocaps|ctrl:swapcaps|ctrl:swapcaps_hyper) ;;
      *) result+=("$option") ;;
    esac
  done
  result+=("$preferred")
  local IFS=,
  printf '%s\n' "${result[*]}"
}

# XKB option names in a GVariant string array contain only these characters.
xkb_gvariant_csv() {
  local value="$1" token
  local -a options=()
  value="${value#@as }"
  [[ "$value" == \[*\] ]] || return 1
  value="${value:1:${#value}-2}"
  value="${value//[[:space:]]/}"
  [[ -n "$value" ]] || return 0
  IFS=, read -r -a options <<<"$value"
  for token in "${options[@]}"; do
    [[ "$token" =~ ^\'[a-zA-Z0-9_:+.-]+\'$ ]] || return 1
  done
  printf '%s\n' "${value//\'/}"
}

xkb_csv_gvariant() {
  local value="$1" option separator=''
  local -a options=()
  IFS=, read -r -a options <<<"$value"
  printf '['
  for option in "${options[@]}"; do
    printf "%s'%s'" "$separator" "$option"
    separator=', '
  done
  printf ']\n'
}
