# Desktop settings

Managed Cinnamon and Fcitx/Mozc snapshots captured and restored by
`lm-desktop-settings.sh`.

## Capture and check

Run commands as the logged-in desktop user, not with `sudo`.

```sh
# Capture the complete managed desktop, including Cinnamon applets and Fcitx.
./lm-desktop-settings.sh capture
./lm-desktop-settings.sh check

# Capture or check only Cinnamon keyboard shortcuts.
./lm-desktop-settings.sh capture-keybindings
./lm-desktop-settings.sh check-keybindings
```

The focused keybinding commands operate only on
`/org/cinnamon/desktop/keybindings/`, including custom shortcuts, window
manager shortcuts, and media-key bindings. They replace or compare only the
matching `desktop/keybindings` sections in `cinnamon.dconf`; other Cinnamon
settings, applet JSON snapshots, and the Fcitx profile are left untouched.
They do not include input-source layout configuration under
`/org/cinnamon/desktop/input-sources/`.

`capture-keybindings` is safe to repeat. It normalizes the home directory to
`@HOME@`, verifies the merged sections before replacing the snapshot, and
refuses to overwrite the snapshot if the live dconf subtree is empty or
verification fails. Review `git diff -- manifests/desktop/cinnamon.dconf`
before committing. `check-keybindings` is read-only and exits nonzero when the
tracked keybindings differ from the current desktop.

## Launcher

`cinnamon.dconf` manages Super+Space as the sole Rofi launcher binding and
retains XF86Keyboard for switching keyboard layouts. The five files in
`launcher-actions/` are separately installed by `cinnamon/launcher-actions.sh`
from the repository root. They are not captured from the live application
directory. See [LMDE launcher setup](../../cinnamon/).

Super+L and Ctrl+Alt+L lock the screen, with XF86ScreenSaver retained.
The Looking Glass shortcut is disabled to avoid a conflict with Super+L.

## Portable input policy and local display settings

The snapshot does not capture, reset or enforce `text-scaling-factor` or
`xkb-options`. Keep display scaling local. The restore/check workflow manages
Caps Lock separately, using native XKB rules to select
`caps:ctrl_shifted_capslock` or `caps:ctrl_modifier`, and preserving other
XKB options. `apply-caps` and `check-caps` perform this focused operation
without restoring the desktop. A fallback is not drift when the preferred
option is unavailable.

Flameshot uses both `Print` and `<Super><Shift>s`. The latter is the primary
portable shortcut. Do not recapture a Print-only configuration.
