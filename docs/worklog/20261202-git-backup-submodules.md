# Git working-tree backups with submodules

On 2026-12-02, `git backup --dry-run` on LMDE 7 failed in `atomlgfx`
because the command rejected its initialized `third_party/LovyanGFX`
submodule. The installed command links directly to `bin/git-backup` in
this checkout.

The command now traverses initialized submodules recursively and applies
each worktree's own Git ignore rules. Missing and empty uninitialized
submodule paths count as skipped. The command still rejects unregistered
nested repositories and symlinked submodule paths.

The installed command's dry run selected 672 files, including 530 from
LovyanGFX. A live backup to a temporary directory also reported 672 files
and zero skipped paths. An independent check matched every archive entry
and its contents against the two worktrees and confirmed no `.git` metadata
was present. The temporary archive was removed after verification.

The focused backup and command-option tests passed, along with Bash syntax
checks and ShellCheck. The live check used Git 2.47.3 and GNU tar 1.35.
