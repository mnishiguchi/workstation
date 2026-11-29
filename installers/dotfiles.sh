#!/usr/bin/env bash
# Shared dotfile verification and apply flow for the platform bootstraps.

sync_dotfiles() {
  local checkout="$1" check="$2" output status=0 changes
  if [[ ! -f "$checkout/install.sh" ]]; then
    printf 'Error: dotfile installer missing at %s/install.sh\n' "$checkout" >&2
    return 1
  fi

  printf 'Checkout: %s\n' "$checkout"
  if changes=$(git --no-optional-locks -C "$checkout" status --short 2>/dev/null) && [[ -n "$changes" ]]; then
    printf '%s\n' 'Local dotfiles changes are preserved.' >&2
  fi
  output=$(bash "$checkout/install.sh" --verify 2>&1) || status=$?
  case "$status" in
    0)
      printf '%s\n' 'Dotfiles already synchronized.'
      ;;
    3)
      printf '%s\n' "$output"
      if [[ "$check" == true ]]; then
        return 3
      fi
      bash "$checkout/install.sh" --force || return 1
      bash "$checkout/install.sh" --verify
      ;;
    *)
      printf '%s\n' "$output" >&2
      return 1
      ;;
  esac
}
