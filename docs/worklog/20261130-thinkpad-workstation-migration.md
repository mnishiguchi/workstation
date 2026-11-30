# LMDE workstation checkout migration

On the LMDE 7 ThinkPad, the clean dotfiles checkout at commit `38b952d`
matched the renamed workstation remote's main branch. Both repositories had
clean worktrees and no stashes. Verified complete bundles of their refs are in
`~/Projects/backups/workstation-migration-20261130-thinkpad/`; the separate
installers checkout, including its local branch, remains in place.

Changed origin to `git@github.com:mnishiguchi/workstation.git`, created
`backup/pre-workstation`, moved the checkout to `~/Projects/workstation`,
and retained `~/Projects/dotfiles` as a compatibility symlink. Root
`install.sh --verify` passed before and after the move; the migration
regression test passed. The LMDE bootstrap check after the move reported the
dotfiles already synchronized, but also reported drift: mise tools need
configuration or installation, the expected 1Password APT source is missing,
Cinnamon settings differ, and five workstation launcher actions are missing.
A fresh Fish login shell's `dotfiles-doctor` reported missing `nvim` and `yazi`
on PATH; its other checks passed. These findings were not repaired during the
checkout migration. Manual desktop and fresh graphical login checks remain.
