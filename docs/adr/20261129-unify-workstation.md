# Consolidate workstation configuration and provisioning

The workstation repository keeps shared configuration at the root and
provisioning under `installers/`. The merge has the original dotfiles and
installers main tips as parents. The initial merge imports the installers tree
exactly, including Git file modes. Integration changes follow in a separate
commit.

Existing configuration links reference files in the dotfiles checkout, often by
absolute path. Keeping the root layout lets users update in place. The old
provisioning tree contains scripts, manifests, and tests that resolve paths
relative to their own location. Importing it as a unit keeps those relationships
and the platform entry points intact.

The Fedora and macOS bootstraps previously both searched for configuration
checkouts. LMDE assumed a sibling checkout. All three could clone dotfiles.
The bootstraps now share the same verification and repair flow and default to
the repository root. The explicit `DOTFILES_DIR` override still accepts an
existing configuration checkout supporting `install.sh --verify`.

Provisioning retains ownership of system packages, runtime setup, and desktop
restore. The root installer links configuration, and the doctor reports on
the resulting environment. Both workflows remain independently runnable.
CI now runs from the repository root, with provisioning jobs using the
`installers/` directory. The documentation index links historical decisions
and worklogs in place.

Publish by fast-forwarding the renamed dotfiles repository. Confirm hosted
CI and the live platform checklist before archiving the former installers
repository. See [migration and rollback](../migration.md).
