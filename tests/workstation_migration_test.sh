#!/bin/bash
# Existing configuration links survive updating the checkout in place.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' EXIT
# macOS temporary paths can pass through /var, a symlink to /private/var.
TMP=$(cd -- "$TMP" && pwd -P)
export HOME="$TMP/home"
export XDG_CONFIG_HOME="$HOME/.config"
unset DOTFILES_DIR

OLD="$TMP/legacy checkouts/dotfiles"
mkdir -p "$OLD" "$HOME"
cp -R "$ROOT/install.sh" "$ROOT/bash" "$ROOT/installers" "$OLD"
bash "$OLD/install.sh" --only shell
[[ ! -e "$XDG_CONFIG_HOME/fish" ]]
# Existing user configuration is outside the managed shell scope.
mkdir -p "$XDG_CONFIG_HOME/fish"
printf "user configuration\n" > "$XDG_CONFIG_HOME/fish/config.fish"
before=$(readlink "$HOME/.bashrc")

for platform in macos fedora-asahi; do
  bash -c '
    source "$1"
    [[ "$DOTFILES_DIR" == "$2" ]]
  ' _ "$OLD/installers/$platform-bootstrap.sh" "$OLD"
done

# The old checkout path can remain an alias after an optional directory move.
mv "$OLD" "$TMP/workstation"
ln -s "$TMP/workstation" "$OLD"
bash "$TMP/workstation/install.sh" --only shell --verify
[[ "$(readlink "$HOME/.bashrc")" == "$before" ]]
[[ "$HOME/.bashrc" -ef "$TMP/workstation/bash/bashrc" ]]

# If the alias is removed later, preview drift, then rebuild and verify links.
unlink "$OLD"
if bash "$TMP/workstation/install.sh" --only shell --verify; then
  exit 1
else
  [[ "$?" == 3 ]]
fi
[[ "$(readlink "$HOME/.bashrc")" == "$before" ]]
bash "$TMP/workstation/install.sh" --only shell --force
bash "$TMP/workstation/install.sh" --only shell --verify
[[ "$(readlink "$HOME/.bashrc")" == "$TMP/workstation/bash/bashrc" ]]

grep -qx "user configuration" "$XDG_CONFIG_HOME/fish/config.fish"
