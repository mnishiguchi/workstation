# Fedora Asahi dotfiles review

Date: 2026-11-29

Machine: 16-inch MacBook Pro (2021, M1 Pro), Fedora Asahi Remix 45 KDE
Wayland prerelease, aarch64.

In an isolated Neovim startup using the workstation's installed plugins,
`/usr/bin/clangd` initialized and attached to a C buffer even with a stale
Mason `clangd` first on `PATH`. With system binary discovery disabled in the
same test, Mason's copy remained disabled. Simulated macOS arm64 and Linux
x86_64 retained the existing command lookup.

The installer, doctor and snippet regressions exercised link installation,
drift, reruns, desktop launcher selection and mocked clipboard operations.
The named KDE snippet workflow still needs a live clipboard check. A
KRunner snippet picker remains an experiment.
