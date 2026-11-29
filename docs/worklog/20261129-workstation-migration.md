# Workstation checkout migration

On Fedora Asahi Remix 45, moved the clean dotfiles checkout to
`~/Projects/workstation`, changed origin to the workstation repository, and
kept `~/Projects/dotfiles` as a compatibility symlink for existing absolute
configuration links. The workstation remote main matched the previous HEAD
`ac7d1e9`; `backup/pre-workstation` preserves that revision locally.

Verified complete Git bundles for both previous repositories are in
`~/Projects/backups/workstation-migration-20261129/`. The ignored old
installers `nvim.log` was copied there before removing the separate installers
checkout. Both worktrees were clean, with no stashes, before migration.

Before and after the move, the Fedora Asahi bootstrap `--check` and root
`install.sh --verify` passed. A fresh Fish login shell's `dotfiles-doctor`
reported no required failures and one advisory: no accessible tmux server.
The bootstrap dotfiles section reported that configuration was already
synchronized. Existing links still use the compatibility alias; manual desktop
and fresh-login acceptance remain subject to the platform guide's limitations.
