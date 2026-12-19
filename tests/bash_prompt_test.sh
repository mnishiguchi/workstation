#!/usr/bin/env bash
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
export HOME="$TMP/home" WORKSTATION_NO_BLE=1 TERM=xterm
mkdir -p "$HOME" "$TMP/repo"
cd "$TMP/repo"
git init -q -b main
git -c user.name=Test -c user.email=test@example.invalid commit --allow-empty -qm initial
printf a > tracked
git add tracked
printf b >> tracked
printf c > untracked
export ROOT
bash --noprofile --norc -ic 'source "$ROOT/bash/bashrc"; export WORKSTATION_PROMPT_COLOR=0 WORKSTATION_PROMPT_ASCII=1; [[ $(git_branch_prompt) == " (main|+1!1?1)" ]] || exit 1; type ga >/dev/null; type y >/dev/null' </dev/null
git add -A
git -c user.name=Test -c user.email=test@example.invalid commit -qm clean
bash --noprofile --norc -ic 'source "$ROOT/bash/bashrc"; export WORKSTATION_PROMPT_COLOR=0 WORKSTATION_PROMPT_ASCII=1; [[ $(git_branch_prompt) == " (main|OK)" ]] || exit 1; bash_prompt; [[ $PS1 == *"\w"* ]] || exit 1; unset WORKSTATION_PROMPT_COLOR; [[ $(git_branch_prompt) == *$'"'"'\001\033[1;35m\002'"'"'* ]]' </dev/null
printf 'bash_prompt_test: ok\n'
