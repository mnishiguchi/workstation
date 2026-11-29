# macOS configuration

Follow the [macOS setup guide](../installers/docs/macos-setup.md) for Homebrew,
fonts, Mise, and the login shell. The
[configuration guide](../docs/configuration.md) covers managing and checking
the shared links.

Alacritty 0.14 or later uses the shared terminal launcher to find Homebrew
tools and attach to tmux `main`. If tmux is unavailable, it opens the login
shell. Open Alacritty from the Dock to verify Fish, tmux, and font rendering.
See the [local font override](../alacritty/) for display-specific settings.

## Launch Alacritty with Command + Return

1. In Shortcuts, reuse the existing Alacritty shortcut or create one with
   an **Open App** action for Alacritty.
2. In **Details**, add **Command + Return** as the keyboard shortcut.
   Enable **Use as Quick Action** and **Services Menu** if needed, and
   allow the shortcut to continue without input.
3. Test it from Finder or run `shortcuts run Alacritty` to check the action.
   If another app intercepts the key combination, check its shortcuts and
   **System Settings > Keyboard > Keyboard Shortcuts > Services**.

To share the workflow, use **File > Export > Anyone** and review the exported
workflow before committing it. Apple receives a copy for validation. Check
the keyboard binding separately after importing the workflow.

## Clipboard and snippets

- [CopyQ setup and Command+Shift+V](../installers/docs/copyq.md#macos-13-and-newer)
- [Spotlight snippet apps](../snippets/README.md#macos-spotlight-snippet-applications)
