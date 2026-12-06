# Cinnamon lock shortcut — 2026-12-06

The managed Cinnamon snapshot disables the Looking Glass binding and assigns
Super+L, Ctrl+Alt+L, and XF86ScreenSaver to the native screensaver action.
On the current X-Cinnamon session, both GSettings writes were applied twice;
the resulting values were `@as []` and
`['<Super>l', '<Control><Alt>l', 'XF86ScreenSaver']`, respectively.
The user verified the shortcuts in the live session.
