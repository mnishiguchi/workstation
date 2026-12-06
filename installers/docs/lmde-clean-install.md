# LMDE 7 Clean Installation

Reinstall LMDE using the workstation checkout, then restore personal data with
Pika Backup. Timeshift is only an emergency rollback of the old system. The
bootstrap does not restore personal files, credentials, browser profiles, or
project repositories.

## 1. Prepare

- Run Pika Backup and test restoring several files.
- If the backup is encrypted, store its password separately.
- Verify the Family Emergency Kit is complete and accessible.
- Create a fresh 1PUX export if an offline 1Password backup is needed. Desktop
  1PUX exports are unencrypted, so store one only in encrypted storage.
- Record which important accounts use passkeys. Desktop 1PUX exports do not
  include passkeys, so migrate or recreate them separately.
- Create a final Timeshift snapshot on an external drive.
- Review untracked files, stashes, and unpushed branches.
- Capture desktop changes:

  ```bash
  cd "$HOME/Projects/workstation/installers"
  ./lm-desktop-settings.sh capture
  git diff -- manifests/desktop
  ```

- Commit and push your workstation changes.
- Disconnect backup drives.

Continue only after the restore test succeeds and all irreplaceable data is
backed up.

## 2. Create the installer USB

Connect only the disposable USB drive, then run:

```bash
cd "$HOME/Projects/workstation/installers"
./lm-usb-writer.sh
```

Before entering the required `ERASE /dev/...` confirmation, verify the USB by
model and capacity and select its whole-disk device (for example, `/dev/sdb`),
not a partition.

## 3. Install LMDE

1. Shut down, connect AC power, and insert the USB.
2. Open the one-time boot menu and select USB.
3. Test the keyboard, touchpad, Wi-Fi, display, and audio in the live session.
4. Open **Install Linux Mint** and choose the automated whole-disk install.

Verify the target disk by model and capacity. If enabling encryption, record
the passphrase before starting. When installation finishes, restart, remove
the USB, and log in.

## 4. Restore the system

Install Git and clone the workstation repository over HTTPS:

```bash
sudo apt update
sudo apt install -y git

mkdir -p "$HOME/Projects"
cd "$HOME/Projects"
git clone https://github.com/mnishiguchi/workstation.git
cd workstation/installers
```

Restore the managed system state:

```bash
./lm-bootstrap.sh --upgrade
```

For a secondary or resource-constrained workstation, select the lightweight
profile instead (the default, `full`, retains the established toolchain):

```bash
./lm-bootstrap.sh --profile lightweight --check
./lm-bootstrap.sh --profile lightweight --upgrade
```

The lightweight profile installs the core APT manifest, shared dotfiles,
font and diff extras, Mise-managed Neovim/Yazi/Just, Pika Backup as a system
Flatpak, Brave, 1Password, Cinnamon/Fcitx settings and Fish. Slack and Discord
are optional desktop clients. The profile also skips VS Code, Überzug++,
Docker and the full runtime/build/embedded tools by default. Switching
profiles preserves installed applications and their data. The profile also
controls what `--check` expects. `--only` explicitly selects sections within
the chosen profile (for example, `--profile lightweight --only docker` opts
into Docker). Omitting `--profile` retains full behavior, including for
`--only flatpak`, which manages Slack, Discord and Pika Backup.

On the MacBook Air, open [Slack](https://app.slack.com/) and
[Discord](https://discord.com/app) in the browser you already use. In Brave,
use **Menu > Save and Share > Install page as app** if you want a dedicated
window. Quit the desktop clients during the trial and check notifications
after idle and suspend, voice calls, and screen sharing. For Slack huddles,
Slack documents [Chrome support on Linux](https://slack.com/help/articles/4402059015315-Use-huddles-in-Slack).
If you use Chrome, try [Memory Saver](https://support.google.com/chrome/answer/12929150)
and keep a site active if tab deactivation interferes with its notifications.
Keep a desktop client available if your workflow needs it. To install one
individually, run `flatpak install --system flathub com.slack.Slack` or
`flatpak install --system flathub com.discordapp.Discord`.

For embedded development on the full profile, see the
[embedded development guide](embedded-development.md) for versioned ESP-IDF,
Mix archives, serial permissions and diagnostics. The lightweight profile
remains unchanged.

Use `--skip-shell-change` to keep Bash temporarily; see `--help` for selective
restoration. Install Codex CLI separately using the
[official standalone installer](https://developers.openai.com/codex/cli)
as described in [Codex CLI setup](codex-cli.md).

After the bootstrap completes, sign in to 1Password using the Emergency Kit and
allow vault data to synchronize from the Family account. Do not restore
`~/.config/1Password` as the normal recovery method. Verify several important
logins before deleting any old backups.

Reboot to apply session, shell, Docker group, desktop, and input-method changes:

```bash
sudo reboot
```

## 5. Validate the clean desktop

Before reconnecting the backup drive or restoring personal configuration, log
in to the rebooted system and verify that the desktop, file manager, terminal,
browser, keyboard input, and managed shortcuts work normally.

Set text scaling locally using Cinnamon settings; it is not captured or
reset by the shared snapshot. For example, 100% on the 1440x900 MacBook Air
and 130% on the ThinkPad were selected during live setup. Confirm Caps Lock
acts as Ctrl and, when supported, Shift+Caps Lock toggles Caps Lock. LMDE 7
with `xkb-data 2.42-1` uses the compatibility option; a later native XKB update
can be adopted using `./lm-desktop-settings.sh apply-caps`.

Check Super+Shift+S opens Flameshot (Print is retained where present),
Super+V opens CopyQ, Super+Enter opens the terminal, and Japanese conversion
works in a real application. Run `dotfiles-doctor`, `codex --version`, and the
selected profile's `--check`. Docker is advisory in the doctor when omitted.

Check Super+Space opens Rofi and the power actions appear in its application
search. See [LMDE launcher setup](../cinnamon/) for targeted changes and
safe verification.

Check that both Super+L and Ctrl+Alt+L lock the screen; unlock between checks.

Resolve any problems before restoring application configuration so bootstrap
issues can be distinguished from restored user state.

## 6. Restore personal data

Reconnect the backup drive and restore personal files from Pika. Do not restore
these directories wholesale:

```text
~/.cache
~/.config
~/.local
```

Restore browser profiles, application data, credentials, `~/.ssh`, and
`~/.gnupg` selectively. Keep `~/.config/1Password` out of this restoration:
sign in through the Emergency Kit and let the Family account synchronize vault
data. Clone published projects from GitHub and restore only local-only work
from Pika.

Validate the result using the profile selected for the initial restore:

```bash
cd "$HOME/Projects/workstation/installers"
./lm-bootstrap.sh --check
# For a lightweight restore, use ./lm-bootstrap.sh --profile lightweight --check.

git status --short
ssh -T git@github.com
```

## 7. Create a new backup baseline

Create a Timeshift snapshot named `Clean LMDE 7 baseline`, then run a new Pika
Backup and test restoring several files. Keep the preinstallation backups until
the bootstrap check passes, personal files are present, GitHub access works,
and the new restore test succeeds.
