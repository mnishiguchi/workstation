# Workstation commands

Run `./install.sh --only bin` from the repository root to link these commands
into `~/.local/bin`. For snippet data and launcher setup, see the
[snippet guide](../snippets/README.md).

| Command | Description | Dependency |
| --- | --- | --- |
| `dotfiles-doctor` | Check managed links and terminal tool health | `bash` |
| `dotfiles-snippets` | Validate, evaluate, and copy shared text/command snippets | `bash`, clipboard provider |
| `dotfiles-macos-snippets-sync` | Generate and verify native Spotlight snippet apps (macOS only) | `osacompile` |
| `dotfiles-menu` | Select a line from a Rofi menu (Linux only) | `rofi` |
| `dotfiles-launcher` | Combined Rofi application and snippet menu (Linux only) | `rofi` |
| `age-file` | Encrypt or decrypt a file with an `age` passphrase | `age` |
| `bashpaste` | Review and run a Bash snippet from the clipboard | `bash`, `pbpaste` |
| `extract` | Extract a supported archive into the current directory | `tar`, `unzip`, or `gzip` |
| `git-backup` | Snapshot a Git working tree to a compressed archive | `git`, GNU `tar` |
| `git-changed` | List existing files changed from a Git base branch | `git` |
| `hexdocs` | Open Hex documentation for an Elixir package | `mix`, Hex |
| `hexpm` | Search for packages on Hex.pm | `python3`, `xdg-open`, `gio`, or macOS `open` |
| `debian-kernel-prune` | Inspect and safely purge old Debian/LMDE kernels | `bash`, `dpkg-query`, `apt-get`, `sudo` (for apply) |
| `mp4-to-gif` | Convert a video to an optimized animated GIF | `ffmpeg` |
| `image-share` | Optimize a still image for blog posts and web sharing | `ImageMagick` |
| `video-share` | Make a smaller MP4 and normalize audible audio for sharing | `ffmpeg`, `ffprobe` |
| `mkarchive` | Create a tarball or ZIP archive | `tar`, `gzip`, or `zip` |
| `mkgpg` | Create a GPG-encrypted compressed archive | `tar`, `gzip`, `gpg` |
| `notes` | Initialize or list zk notes in Neovim | `nvim`, `zk`, `zk-nvim` |
| `onepassword-backup` | Encrypt, verify, and restore 1Password 1PUX backups | `age` |
| `pbcopy` | Copy standard input to the system clipboard | Native macOS or `wl-clipboard`, `xclip`, or `xsel` |
| `pbpaste` | Write the system clipboard to standard output | Native macOS or `wl-clipboard`, `xclip`, or `xsel` |
| `port-who` | Show the process listening on a TCP or UDP port | `ss` (Linux), `lsof` (macOS) |
| `retry` | Retry a command with a configurable delay | `bash` |
| `tmp-cleanup` | Inspect or change native temporary-file cleanup settings (Linux only) | `systemd` 256+, `sudo` (for changes and privileged inspection) |

## Image sharing

```bash
image-share photo.jpg
image-share --max-size 1200x1200 --max-kib 250 photo.jpg
image-share screenshot.png screenshot-blog.png
image-share --max-kib 0 screenshot.png screenshot-blog.png
image-share photo.jpg photo-blog.jpg
```

The default output is a separate `INPUT_STEM-share.webp`, up to 1600×1600
pixels and 500 KiB. The command corrects EXIF orientation before stripping
metadata (including EXIF, GPS, IPTC, XMP and ICC profiles), maintains aspect
ratio, and never upscales. It starts at WebP/JPEG quality 82, reducing quality
as far as 65 and then dimensions if necessary to fit the byte limit. It does
not automatically reduce the long edge below 640 pixels. If the limit cannot
be met, no output is published. `--max-kib 0` disables the byte limit.

Use PNG for lossless screenshots and diagrams (at the resulting dimensions),
or JPEG when the publishing platform does not support WebP. JPEG flattens
transparency onto white; PNG and WebP preserve transparency. Animated and
multi-page images are not supported. Metadata removal does not redact visible
personal information; wide-gamut images may show color changes after profile
removal. DPI is not a useful optimization target for browser display; pixel
dimensions and compression determine the file size.

The original is preserved; use `--force` to replace a separate output file.
Without `--force`, publishing requires hard-link support on the destination
filesystem (normal Linux and macOS local filesystems).
The output may be larger than an already optimized original, especially when
converting to PNG. ImageMagick is already in the LMDE and Fedora package
manifests; on macOS install it with `brew install imagemagick` or the optional
Brewfile. Input format support depends on the installed ImageMagick delegates.

## Video sharing

```bash
video-share recording.mov
video-share --max-size 1920x1080 --crf 25 recording.mov
video-share -f recording.mov custom-share.mp4
```

The default output is a separate H.264 MP4 at up to 1280×720, with AAC audio
at 96 kb/s and normalization toward −16 LUFS for audible tracks. The
command uses the first video and audio streams and saves the output only
when it is smaller than the input. If it cannot shrink the file, try a higher
CRF or smaller size. Use `--force` to replace a separate output file.

## Debian and LMDE kernel cleanup

Run `debian-kernel-prune` to inspect installed kernels, then
`debian-kernel-prune --dry-run` to review the simulated APT plan. Use
`--keep RELEASE` for any additional known-good fallback. The command protects
the running kernel and at least the three newest installed kernels. Before
running `--apply`, check that you have a bootable fallback.
Applying requires a terminal, an explicit `PURGE` response and APT confirmation.
The command verifies that APT will purge only the candidate kernels and their
associated headers.

## Temporary-file cleanup (Linux)

```bash
tmp-cleanup
tmp-cleanup hourly
tmp-cleanup daily
tmp-cleanup weekly
tmp-cleanup age
tmp-cleanup age 1d
tmp-cleanup age 6h
tmp-cleanup preview
tmp-cleanup usage
tmp-cleanup now
tmp-cleanup age reset
tmp-cleanup reset
```

The default command is read-only. Status and age inspection normally run
without sudo, but retry with sudo if system tmpfiles configuration files
are not readable. Schedule changes use the existing
`systemd-tmpfiles-clean.timer`, via a named drop-in managed by this command.
They require sudo and systemd 256 or later. Reset removes only that drop-in;
other local settings remain in effect. A hand-edited drop-in is not replaced
or removed. Check the displayed effective schedule if other overrides exist.

The installer only links the utility; it does not change system settings.
Schedule and retention are independent. `age` shows the configured `/tmp`
rule, including a warning if its age is `-` (age-based cleanup disabled).
`age 1d` enables one-day retention; `age 6h` enables six-hour retention.
Use positive whole hours, days or weeks (1–999); `age off` disables age-based
cleanup for that rule. Changing age does not immediately run cleanup.

Retention changes support one simple directory rule for `/tmp` in the
active `tmp.conf` under `/etc/tmpfiles.d` or `/usr/lib/tmpfiles.d`. The
command changes only the age field and preserves other rules and comments.
When using a vendor file, it creates a same-name local override, which
shadows later vendor updates until reset. It rejects ambiguous or unsupported
rules rather than adding duplicate entries. Original and last-applied files
are saved in `/etc/tmpfiles.d/.workstation-tmp-cleanup/`. `age reset` restores
the original local file or removes the generated local override. If the
managed file was edited independently, the command refuses to overwrite or
reset it; reconcile the configuration and backup manually. `reset` without
`age` still resets only the timer.

`preview` uses `systemd-tmpfiles --clean --dry-run --prefix=/tmp` to preview
eligible deletions. `usage` lists the largest entries in `/tmp` on its own
filesystem. `now` starts the standard cleanup service for **all** configured
paths, not only `/tmp`. Review the preview before enabling a shorter age;
programs may rely on old temporary files. Files that are too recent or
excluded by systemd rules can remain after cleanup.

On systems with a RAM-backed `/tmp`, use disk-backed storage for large
development artifacts rather than relying on more frequent cleanup.

```bash
mkdir -p "$HOME/.cache/tmp"
chmod 700 "$HOME/.cache/tmp"
mktemp -d -p "$HOME/.cache/tmp"
```
