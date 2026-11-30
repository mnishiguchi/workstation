# Codex CLI

Use the [official standalone Codex CLI installer](https://developers.openai.com/codex/cli)
for Linux and macOS rather than adding a Node runtime solely for Codex.
Install or update as the normal user:

```sh
curl -fsSL https://chatgpt.com/codex/install.sh | sh
```

Review the official installer before executing it if desired. Open a fresh
terminal and verify:

```sh
command -v codex
codex --version
```

Run `codex` in a project and sign in interactively. Do not commit credentials,
copy authentication state between machines, or automate sign-in. The bootstrap
intentionally does not download this optional service client; the same manual
procedure works for both profiles. The MacBook Air reported `codex-cli 0.172.0`
under `~/.local/bin/codex` during the 2026-11-30 setup; this is an observation,
not a pinned version. Authentication was not yet verified.
