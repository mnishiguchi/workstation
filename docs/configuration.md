# Configuration and diagnostics

From the workstation checkout, preview, apply and verify the shared dotfiles:

```bash
./install.sh --check
./install.sh
./install.sh --verify
```

Use `./install.sh --help` to see the available sections. If a file conflicts,
review `./install.sh --check --force` before applying with `--force`. Conflicts
are backed up under `~/.dotfiles-backup/<host>/`.

Run `dotfiles-doctor` from a fresh login shell after setup or an OS upgrade.
Use `--verbose` to see all managed links and resolved executables. Docker and
Compose checks are advisory and work with a stopped Colima VM.
Use `dotfiles-doctor --embedded` for opt-in Linux embedded tool version and
active dialout membership checks. These are advisory too; no device is opened
and no SDK is activated. Use the platform bootstrap's `--check` for managed
package and Mise state.

| Check | Ready | Drift or failure | Usage error |
| --- | --- | --- | --- |
| `./install.sh --verify` | 0 | 3 for drift, 1 for errors | 1 |
| `dotfiles-doctor` | 0, including advisory warnings | 1 for required checks | 2 |

See the [command reference](../bin/README.md),
[shared snippets and launchers](../snippets/README.md), and
[CopyQ setup and shortcuts](../installers/docs/copyq.md).
