# Bash-first workstation

Bash is the only managed login shell on LMDE, Fedora Asahi and macOS.
On macOS use Homebrew Bash, not the system Bash 3.2. No shell startup downloads or builds ble.sh.

## Migration

1. Review the patch and run `bash install.sh --verify`, then `bash install.sh`
   (use `--force` only after reviewing the existing link conflicts and backups).
2. Install the platform package manifest via the normal bootstrap. For ble.sh,
   run `bash installers/user/blesh-install.sh` (or `just install-blesh`).
   The default revision is in `installers/manifests/blesh-version.txt`.
3. Start `bash -i` (Homebrew Bash on macOS). Test completion, suggestions,
   abbreviations, Ctrl-R/T, Alt-C, mise, direnv, zoxide, yazi and Git prompt.
4. Run the platform bootstrap with `--only shell` (macOS can additionally use
   `--update-tmux`). Log out and back in. For existing tmux servers, update
   `default-shell` to the new login shell; existing panes are not changed.
5. Run `dotfiles-doctor`.

Use `WORKSTATION_NO_BLE=1 bash -i` to start without ble.sh. For a completely
clean shell use `bash --noprofile --norc`.
Existing Fish installations and configuration are not removed automatically.
If an old configuration symlink points to the removed repository file,
review and remove that symlink manually if no longer needed.

## Prompt

The Git suffix displays branch, ahead (↑), behind (↓), staged (+), modified (!),
untracked (?) and stash (*) counts. The prompt uses one porcelain status call.
Plain Bash retains aliases; ble.sh adds visible abbreviations. Historical
completion limit 100, timeout 1000 ms and disabled audible bell are retained.

## Provisioning and updates

All three platform bootstraps include a `blesh` section. Use `--only blesh`
to install or `--only blesh --check` to inspect the pinned installation.
The installer records a revision receipt after a successful build; repeated
runs skip network and build work when the receipt and entry point match.
An older manually installed copy without a receipt is rebuilt once.
To evaluate another revision, pass its full SHA explicitly; update the manifest
only after testing. The receipt is not a cryptographic integrity check.

`just check`, `just install`, `just install-blesh`, `just doctor` and
`just snapshot` provide local maintenance shortcuts. Snapshots contain HEAD,
not uncommitted changes.

## Verification limits

Revision 152942758f567e51fd17bdc7b3783d27b3c476aa was installed and attached
on LMDE on 2026-12-19; all 19 abbreviations were registered. Login shell and
tmux default shell were both /usr/bin/bash. Interactive keybindings, fresh
GUI login, daily use and native Fedora/macOS installation remain unverified.

### Fish-style prompt

Bash preserves complete directory components (with `~` for home) and uses colored Git status counts (● staged,
✚ unstaged, … untracked, ⚑ stash, ↑/↓ upstream, ✖ conflicts, ✔ clean).
Set `WORKSTATION_PROMPT_ASCII=1` for ASCII Git indicators or
`WORKSTATION_PROMPT_COLOR=0` to disable Git indicator colors. Neither requires ble.sh.
