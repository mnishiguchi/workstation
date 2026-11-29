# Rofi

The native `rofi-combi-menu` and `rofi-snippets-modi` commands remain available;
existing bindings and theme do not need to change. `dotfiles-snippets` without
a name opens the Rofi selector. The Rofi module uses the shared parser. Its
selection action still types using `xdotool` (X11). For `ROFI_RETV=2`, it copies
the evaluated value rather than raw command text. Actual Shift+Enter handling
depends on Rofi's key configuration. Use `dotfiles-snippets --raw NAME` for
literal command text.

Optional `--paste` uses Ctrl+V on X11 with `xdotool` only if the original window
is still focused. It is not suitable for terminals that use Ctrl+Shift+V. On
Wayland, automatic paste is not attempted; copy mode works with a supported
clipboard provider.

`dotfiles-menu` and `dotfiles-launcher` are Linux/Rofi interfaces. On macOS,
Spotlight is the application and snippet launcher.

See the [shared snippet guide](../snippets/README.md) for data and the
[Cinnamon launcher guide](../installers/cinnamon/) for shortcuts and power actions.
