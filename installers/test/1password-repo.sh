#!/usr/bin/env bash
set -euo pipefail
repo="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
legacy="$tmp/1password.list"
sources="$tmp/1password.sources"
entry='deb [arch=amd64 signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/amd64 stable main'
check() {
  local expected="$1" actual
  actual=$(python3 "$repo/debian/1password-repo.py" "$legacy" "$sources")
  [[ "$actual" == "$expected" ]] || { echo "expected $expected, got $actual" >&2; exit 1; }
}
check missing
printf '%s\n' "$entry" > "$legacy"
check legacy
cat > "$sources" <<'SOURCE'
# This file is automatically added and configured by the 1Password package.
Types: deb
URIs: https://downloads.1password.com/linux/debian/amd64
Suites: stable
Components: main
Architectures: amd64
Signed-By: /usr/share/keyrings/1password-archive-keyring.gpg
SOURCE
cp "$sources" "$tmp/original.sources"
check duplicate
# Reconciliation uses fixture files only; never invoke the real main or sudo.
(
  # shellcheck source=debian/1password-install.sh
  source "$repo/debian/1password-install.sh"
  REPO_LIST="$legacy" REPO_SOURCES="$sources" SUDO=''
  reconcile_repo
  reconcile_repo
)
check deb822
cmp "$sources" "$tmp/original.sources"
grep -Fx "# $entry" "$legacy" >/dev/null
printf '\nEnabled: no\n' >> "$sources"
# An Enabled field in a separate stanza must not disable an earlier stanza.
check deb822
cp "$tmp/original.sources" "$sources"
printf 'Enabled: no\n' >> "$sources"
check missing
printf '%s\n' "$entry" > "$legacy"
check legacy
cp "$tmp/original.sources" "$sources"
printf 'Trusted: yes\n' >> "$sources"
check conflict
cp "$tmp/original.sources" "$sources"
sed -i 's/^Signed-By:.*/Signed-By: \/tmp\/wrong.gpg/' "$sources"
check conflict
cp "$tmp/original.sources" "$sources"
printf '\n' >> "$sources"
cat "$tmp/original.sources" >> "$sources"
check conflict
rm "$legacy" "$sources"
(
  # shellcheck source=debian/1password-install.sh
  source "$repo/debian/1password-install.sh"
  REPO_LIST="$legacy" REPO_SOURCES="$sources" SUDO=''
  reconcile_repo
)
check deb822
[[ ! -e "$legacy" ]]
echo '1Password APT source regression checks passed.'
