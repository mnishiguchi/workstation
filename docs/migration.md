# Migrate an existing workstation

## Update in place

Keep the current dotfiles checkout path so absolute symlinks keep working.
Before updating, review local branches, stashes, changes, and untracked files
in both repositories. Commit your work, or save it separately. Git bundles
preserve committed refs. Back up uncommitted configuration and untracked files
separately as needed. Retain the old installers checkout until you have
verified your workstation.

From the existing dotfiles checkout, with a clean worktree:

```bash
git status --short
git branch backup/pre-workstation HEAD
git bundle create /path/to/backup/dotfiles.bundle --all
git bundle verify /path/to/backup/dotfiles.bundle
git -C /path/to/old/installers bundle create /path/to/backup/installers.bundle --all
git -C /path/to/old/installers bundle verify /path/to/backup/installers.bundle

git remote set-url origin https://github.com/mnishiguchi/workstation.git
git fetch origin
git merge --ff-only origin/main
./install.sh --verify
```

If you use an SSH remote, use `git@github.com:mnishiguchi/workstation.git`.
If the fast-forward refuses, reconcile your local commits before proceeding.
Verification exits 0 for ready, 3 for drift, and 1 for errors. For drift,
review `./install.sh --check --force`, apply only the sections you intend to
change, and verify again. Existing path conflicts are backed up under
`~/.dotfiles-backup/<host>/` when you use `--force`.

Run provisioning from `installers/` inside this checkout. Its bootstraps use
the root `install.sh` by default. An inherited `DOTFILES_DIR` points the
configuration step to that explicit checkout, so unset it unless desired.

## Optional directory rename

If you prefer the new directory name, choose an unused sibling path. From the
parent directory, move the checkout and immediately add an alias at its
previous name:

```bash
mv dotfiles workstation
ln -s workstation dotfiles
cd workstation
./install.sh --verify
```

Substitute your actual old directory name. The alias preserves old absolute
links and external scripts that still reference that path. Keep it until
those references are migrated. To repoint managed links directly at the new
path, remove the alias only after confirming it is a symlink to the new
checkout, then preview with `./install.sh --check --force`. Review the planned
backups and link targets before applying `./install.sh --force`. Restore the
alias if anything still needs it.

## Verification

Run the selected platform bootstrap with `--check` before and after a restore.
Run `./install.sh --verify` and `dotfiles-doctor` from a fresh login shell.
Review reported drift before applying changes. A second apply of the dotfiles
section should report that configuration is already synchronized.

| Platform | Live checks |
| --- | --- |
| [LMDE / Cinnamon](../installers/docs/lmde-clean-install.md) | APT, Flatpak, and Mise tools resolve. Check Cinnamon settings, Super+Space opens Rofi, and the power actions appear in search. |
| [Fedora Asahi / KDE](../installers/docs/fedora-asahi.md) | DNF and Mise tools resolve. Verify KDE preferences and shortcuts in Plasma Wayland. Check Super+Space, Fcitx5 and the intended clipboard shortcut. |
| [macOS](../installers/docs/macos-setup.md) | Homebrew and Mise tools resolve in Fish. Check Alacritty and regenerate or verify Spotlight snippet apps if used. |
| [Browser policies](../installers/docs/browser-extensions.md) | For opted-in settings, check policies and extensions in the browser UI after reloading policy and compare with the scripts’ `--check` output. |

Mocked tests cover package and policy command handling. Real installs,
desktop behavior and browser UI checks require a session on each target
platform. Record those results before retiring the old provisioning repository.

## Rollback

For an in-place update, switch a clean worktree to `backup/pre-workstation`
to restore the previous configuration revision and use the old installers
checkout for provisioning. If you moved the checkout, keep or recreate the
old-path alias while reversing the move and check links from a fresh shell.
Review per-path backups under `~/.dotfiles-backup/<host>/` before restoring
any config files. Use the relevant platform or browser guide to roll back a
provisioning change. Switching a Git revision only changes tracked checkout
files.
