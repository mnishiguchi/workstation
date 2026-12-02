#!/usr/bin/env bash
set -euo pipefail

project_dir=$(cd -- "$(dirname -- "$0")/.." && pwd)
git_backup="$project_dir/bin/git-backup"
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT HUP INT TERM

fail() {
  printf '%s\n' "git_backup_test: $*" >&2
  exit 1
}

repo="$test_dir/example repo"
output_dir="$test_dir/archives"
mkdir -p "$repo"

git -C "$repo" init -q
printf '%s\n' tracked >"$repo/tracked.txt"
printf '%s\n' ignored >"$repo/ignored.txt"
printf '%s\n' 'ignored.txt' >"$repo/.gitignore"
git -C "$repo" add tracked.txt .gitignore
printf '%s\n' changed >"$repo/tracked.txt"
printf '%s\n' untracked >"$repo/untracked.txt"

help_output=$($git_backup --help)
[[ $help_output == *'Usage: git backup'* ]] || fail "help did not include usage"

dry_run_output=$(cd "$repo" && "$git_backup" --dry-run)
[[ $dry_run_output == *'Selected:   3 files'* ]] || fail "dry run reported the wrong file count"
[[ $dry_run_output == *'tracked.txt'* ]] || fail "dry run omitted a tracked file"
[[ $dry_run_output == *'untracked.txt'* ]] || fail "dry run omitted an untracked file"
[[ $dry_run_output != *'ignored.txt'* ]] || fail "dry run included an ignored file"

(cd "$repo" && "$git_backup" "$output_dir") >/dev/null
archive=$(find "$output_dir" -maxdepth 1 -type f -name '*.tar.gz' -print -quit)
[[ -n $archive ]] || fail "archive was not created"

archive_contents=$(tar -tzf "$archive")
[[ $archive_contents == *'/tracked.txt'* ]] || fail "archive omitted a tracked file"
[[ $archive_contents == *'/untracked.txt'* ]] || fail "archive omitted an untracked file"
[[ $archive_contents != *'/ignored.txt'* ]] || fail "archive included an ignored file"
[[ $archive_contents != *'/.git/'* ]] || fail "archive included Git metadata"

if (cd "$repo" && "$git_backup" "$repo/backups") >/dev/null 2>&1; then
  fail "an output directory inside the repository was accepted"
fi

submodule_source="$test_dir/submodule source"
git -C "$test_dir" init -q "$submodule_source"
printf 'original\n' > "$submodule_source/tracked.txt"
printf 'ignored.txt\n' > "$submodule_source/.gitignore"
git -C "$submodule_source" add tracked.txt .gitignore
git -C "$submodule_source" -c user.name=Test -c user.email=test@example.invalid commit -qm initial

submodule_path='vendor/sub module'
git -C "$repo" -c protocol.file.allow=always submodule add -q "$submodule_source" "$submodule_path"
git -C "$repo" -c user.name=Test -c user.email=test@example.invalid commit -qm 'Add submodule'
git clone -q "$repo" "$test_dir/uninitialized"
dry_run_output=$(cd "$test_dir/uninitialized" && "$git_backup" --dry-run)
[[ $dry_run_output == *'Missing:    1 paths skipped'* ]] || fail "uninitialized submodule was not counted as missing"

submodule="$repo/$submodule_path"
git -C "$submodule" -c protocol.file.allow=always submodule add -q "$submodule_source" nested
printf 'edited submodule file\n' > "$submodule/tracked.txt"
printf 'untracked submodule file\n' > "$submodule/untracked.txt"
printf 'ignored submodule file\n' > "$submodule/ignored.txt"

submodule_output_dir="$test_dir/submodule archives"
(cd "$repo" && "$git_backup" "$submodule_output_dir") >/dev/null
archive=$(find "$submodule_output_dir" -maxdepth 1 -type f -name '*.tar.gz' -print -quit)
[[ -n $archive ]] || fail "submodule archive was not created"
archive_contents=$(tar -tzf "$archive")
archive_root=${archive##*/}
archived_submodule=${archive_root%.tar.gz}/$submodule_path
[[ $(tar -xOzf "$archive" "$archived_submodule/tracked.txt") == 'edited submodule file' ]] ||
  fail "archive omitted the submodule edit"
[[ $archive_contents == *"$archived_submodule/untracked.txt"* ]] || fail "archive omitted an untracked submodule file"
[[ $archive_contents == *"$archived_submodule/nested/tracked.txt"* ]] || fail "archive omitted a nested submodule file"
[[ $archive_contents != *"$archived_submodule/ignored.txt"* ]] || fail "archive included an ignored submodule file"
[[ $archive_contents != *'/.git/'* && $'\n'$archive_contents$'\n' != *$'/.git\n'* ]] || fail "archive included Git metadata"

git -C "$submodule" init -q standalone
if error=$(cd "$repo" && "$git_backup" --dry-run 2>&1); then
  fail "an unregistered nested repository was accepted"
fi
[[ $error == *"$submodule_path/standalone/"* ]] || fail "nested repository error omitted its path"

mv "$submodule" "$test_dir/displaced-submodule"
ln -s "$test_dir/displaced-submodule" "$submodule"
if error=$(cd "$repo" && "$git_backup" --dry-run 2>&1); then
  fail "a symlinked submodule was accepted"
fi
[[ $error == *"symlinked submodule: $submodule_path"* ]] || fail "symlinked submodule error omitted its path"

printf '%s\n' "git_backup_test: ok"
