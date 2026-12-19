#!/bin/bash
# HOME changes in subshells intentionally leave the parent test unchanged.
# shellcheck disable=SC2030,SC2031,SC2034,SC2154
# Offline regression tests. No Homebrew, network, sudo or real home mutations.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
REAL_BASH=$(command -v bash || true)
TMP="$(mktemp -d)"
TMP="$(cd "$TMP" && pwd -P)"
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home"
unset XDG_CONFIG_HOME XDG_CACHE_HOME XDG_DATA_HOME XDG_STATE_HOME
mkdir -p "$HOME"
export DOTFILES_DIR="$TMP/dotfiles"
# shellcheck source=macos-bootstrap.sh
source "$ROOT/macos-bootstrap.sh"

parse_args --check --only directories,brew --skip-shell-change
[[ "$CHECK" == true && "$CHANGE_SHELL" == false ]]
section_enabled directories
section_enabled brew
if section_enabled shell || section_enabled runtimes || section_enabled copyq || section_enabled colima; then
  echo "unexpected section selected" >&2; exit 1
fi
parse_args --check --only copyq
section_enabled copyq
if section_enabled brew; then echo "unexpected section selected" >&2; exit 1; fi
parse_args --check --only colima
section_enabled colima
if section_enabled brew || section_enabled copyq; then echo "unexpected section selected" >&2; exit 1; fi
parse_args --check --only directories,brew --skip-shell-change
for sections in bogus 'brew,' ',brew' 'brew,,shell'; do
  if (parse_args --only "$sections"); then echo "accepted bad section: $sections" >&2; exit 1; fi
done
section_directories
[[ "$DRIFT" == 1 && ! -e "$HOME/.config" ]]
# CopyQ is an explicit opt-in because its official macOS app needs manual Gatekeeper approval.
COPYQ_MODE=''
run_copyq_installer() { COPYQ_MODE="$1"; return "${COPYQ_INSTALL_STATUS:-0}"; }
CHECK=true
DRIFT=0
section_copyq
[[ "$COPYQ_MODE" == --check && "$DRIFT" == 0 ]]
COPYQ_INSTALL_STATUS=1
section_copyq
[[ "$DRIFT" == 1 ]]
CHECK=false
DRIFT=0
COPYQ_INSTALL_STATUS=0
section_copyq
[[ "$COPYQ_MODE" == install && "$DRIFT" == 0 ]]
# Colima is opt-in and check mode does not start a VM.
COLIMA_MODE=''
run_colima_setup() { COLIMA_MODE="$1"; return "${COLIMA_STATUS:-0}"; }
CHECK=true
DRIFT=0
section_colima
[[ "$COLIMA_MODE" == --check && "$DRIFT" == 0 ]]
COLIMA_STATUS=1
section_colima
[[ "$DRIFT" == 1 ]]
CHECK=false
DRIFT=0
COLIMA_STATUS=0
section_colima
[[ "$COLIMA_MODE" == install && "$DRIFT" == 0 ]]
CHECK=false
DRIFT=0
section_directories
[[ -d "$HOME/.config" && -d "$HOME/.local/bin" ]]
CHECK=true
section_directories
[[ "$DRIFT" == 0 ]]

brew() { printf '%s\n' "$*" >> "$TMP/brew.log"; }
section_brew
grep -F 'bundle check --no-upgrade --verbose' "$TMP/brew.log"
CHECK=false
section_brew
grep -F 'bundle install --no-upgrade' "$TMP/brew.log"

alacritty_path() { printf '%s\n' "$TMP/alacritty"; }
printf '#!/bin/sh\necho alacritty 0.13.2\n' > "$TMP/alacritty"
chmod +x "$TMP/alacritty"
DRIFT=0
section_alacritty
[[ "$DRIFT" == 1 ]]
printf '#!/bin/sh\necho alacritty 0.17.0\n' > "$TMP/alacritty"
DRIFT=0
section_alacritty
[[ "$DRIFT" == 0 ]]
# Mock preflight without touching the host or invoking Homebrew.
sw_vers() { echo 26.7.3; }
xcode-select() { echo /Library/Developer/CommandLineTools; }
xcrun() { echo /usr/bin/clang; }
mkdir -p "$TMP/prefix/var/homebrew/locks" "$TMP/prefix/Cellar"
DOCTOR_REPORT=''
brew() {
  case "$1" in
    --prefix) printf '%s\n' "$TMP/prefix" ;;
    doctor) if [[ -n "$DOCTOR_REPORT" ]]; then printf '%s\n' "$DOCTOR_REPORT"; return 1; fi ;;
    *) printf '%s\n' "$*" >> "$TMP/brew.log" ;;
  esac
}
DRIFT=0
section_preflight
[[ "$DRIFT" == 0 ]]
DOCTOR_REPORT='Warning: Your Command Line Tools are too outdated.'
section_preflight
[[ "$DRIFT" == 1 ]]
DRIFT=0
DOCTOR_REPORT='Warning: Some installed casks are deprecated or disabled.'
section_preflight
[[ "$DRIFT" == 0 ]]
CHECK=false
section_optional
section_build
grep -F 'Brewfile.optional' "$TMP/brew.log"
grep -F 'Brewfile.build' "$TMP/brew.log"
# Consumer checks exit codes, not human output.
mkdir -p "$DOTFILES_DIR"
git init -q "$DOTFILES_DIR"
printf '#!/bin/bash\necho "mkdir example"\nexit 0\n' > "$DOTFILES_DIR/install.sh"
CHECK=true
DRIFT=0
section_dotfiles
[[ "$DRIFT" == 0 ]]
printf '#!/bin/bash\nexit 3\n' > "$DOTFILES_DIR/install.sh"
section_dotfiles
[[ "$DRIFT" == 1 ]]
# Apply is a no-op when ready, reconciles only drift, and refuses errors.
cat > "$DOTFILES_DIR/install.sh" <<'INSTALL'
#!/bin/bash
case "$1" in
  --verify) if [[ -f "$HOME/dotfiles.ready" ]]; then exit 0; else exit 3; fi ;;
  --force) touch "$HOME/dotfiles.ready"; printf 'apply\n' >> "$HOME/dotfiles.log" ;;
  *) exit 1 ;;
esac
INSTALL
CHECK=false
DRIFT=0
section_dotfiles
section_dotfiles
[[ "$(cat "$HOME/dotfiles.log")" == apply ]]
printf '#!/bin/bash\nexit 1\n' > "$DOTFILES_DIR/install.sh"
if (section_dotfiles); then exit 1; fi
# Shell registration, post-change verification, and opt-in tmux update.
mkdir -p "$TMP/bin" "$TMP/prefix/bin"
printf '#!/bin/sh\necho bash 5.2\n' > "$TMP/prefix/bin/bash"
chmod +x "$TMP/prefix/bin/bash"
export PATH="$TMP/bin:$PATH"
LOGIN=/bin/bash
REGISTERED=false
TMUX_SHELL=/bin/bash
login_shell() { printf '%s\n' "$LOGIN"; }
shell_registered() { [[ "$REGISTERED" == true ]]; }
register_shell() { REGISTERED=true; }
chsh() { LOGIN=$2; }
tmux() {
  case "$1" in
    show-options) printf '%s\n' "$TMUX_SHELL" ;;
    set-option) TMUX_SHELL=$4 ;;
    *) return 1 ;;
  esac
}
CHANGE_SHELL=true
CHECK=true
DRIFT=0
section_shell
[[ "$DRIFT" == 1 && "$LOGIN" == /bin/bash && "$REGISTERED" == false ]]
CHECK=false
DRIFT=0
section_shell
[[ "$LOGIN" == "$TMP/prefix/bin/bash" && "$REGISTERED" == true && "$TMUX_SHELL" == /bin/bash ]]
UPDATE_TMUX=true
section_shell
[[ "$TMUX_SHELL" == "$TMP/prefix/bin/bash" ]]
CHECK=true
section_shell
[[ "$DRIFT" == 0 ]]
# Ready Mise tools are not reinstalled; reshim is apply-only.
CHECK=true
DRIFT=0
mkdir -p "$HOME/.config/mise"
touch "$HOME/.config/mise/config.toml"
# Use a persistent marker since mise use runs in a subshell.
mise() {
  printf '%s\n' "$*" >> "$TMP/mise.log"
  case "$1" in
    ls) if [[ -f "$TMP/mise.ready" ]]; then
      printf '%s\n' '{"neovim":[{"requested_version":"latest","installed":true,"active":true}],"yazi":[{"requested_version":"latest","installed":true,"active":true}]}'
    else printf '%s\n' '{}'; fi ;;
    use) touch "$TMP/mise.ready" ;;
    reshim) ;;
    *) return 1 ;;
  esac
}
touch "$TMP/mise.ready"
section_mise
[[ "$DRIFT" == 0 ]]
if grep -Eq '^(use|reshim)' "$TMP/mise.log"; then exit 1; fi
CHECK=false
section_mise
if grep -q '^use' "$TMP/mise.log"; then exit 1; fi
grep -qx reshim "$TMP/mise.log"
rm "$TMP/mise.ready"
section_mise
grep -q '^use --global --yes neovim@latest yazi@latest' "$TMP/mise.log"
# Verify the fresh session receives a clean environment and expected paths.
cat > "$TMP/bin/bash-session" <<'FISH'
#!/bin/bash
set -eu
# Bash 3.2 does not reliably stop on failed [[ ]] assertions with set -e.
[[ -z "${MISE_SHELL:-}" && "$PATH" != *inherited-test* ]] || exit 1
[[ "$#" == 5 && "$1" == -lic && "$4" == /expected/nvim && "$5" == /expected/yazi ]] || exit 1
[[ "$2" == *'command -v nvim'* && "$2" == *'command yazi --version'* ]] || exit 1
FISH
chmod +x "$TMP/bin/bash-session"
MISE_SHELL=bash PATH="/inherited-test:$PATH" verify_fresh_bash "$TMP/bin/bash-session" /expected/nvim /expected/yazi
if verify_fresh_bash "$TMP/bin/bash-session" /wrong/nvim /expected/yazi; then exit 1; fi
# Real Bash coverage in CI: use an isolated configuration and fake tool
# executables, not the user's startup files or Mise installation.
# Expand HOME in the child Bash process.
# shellcheck disable=SC2016
if [[ -n "$REAL_BASH" ]] && [[ $(env HOME="$TMP" "$REAL_BASH" -lc 'printf %s "$HOME"') == "$TMP" ]]; then
  (
    export HOME="$TMP/bash-home"
    mkdir -p "$HOME" "$HOME/tools" "$HOME/other"
    for tool in nvim yazi; do
      printf '#!/bin/sh\nexit 0\n' > "$HOME/tools/$tool"
      chmod +x "$HOME/tools/$tool"
    done
    ln -s "$HOME/tools/nvim" "$HOME/other/nvim"
    # Expand these variables in Bash, not in this Bash process.
    # shellcheck disable=SC2016
    printf 'export PATH="$HOME/other:$HOME/tools:$PATH"\n' > "$HOME/.bash_profile"
    verify_fresh_bash "$REAL_BASH" "$HOME/tools/nvim" "$HOME/tools/yazi"
    # Replace the alias with a different executable to simulate shadowing.
    unlink "$HOME/other/nvim"
    cp "$HOME/tools/nvim" "$HOME/other/nvim"
    if verify_fresh_bash "$REAL_BASH" "$HOME/tools/nvim" "$HOME/tools/yazi"; then exit 1; fi
    printf 'Real Bash path-resolution tests passed.\n'
  )
else
  printf 'Real Bash login resets HOME or is unavailable; integration test skipped.\n'
fi
bash "$ROOT/test/macos-colima-setup.sh"
printf 'macOS bootstrap regression tests passed.\n'
