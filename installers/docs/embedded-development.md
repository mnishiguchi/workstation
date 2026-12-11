# Linux embedded development

Use native Linux packages and Mise for workstation tools. Keep SDKs, AtomVM
source, Nerves systems/toolchains, and PlatformIO framework packages under
their respective upstream or project version management. The tested Fedora
Asahi host is the M1 Pro/aarch64, 16 KiB page-size workstation; the LMDE
ThinkPad is the existing x86-64 reference environment. The initial hardware
and SDK experiment is recorded in the [initial Fedora Asahi
worklog](../../docs/worklog/20261206-fedora-asahi-embedded.md);
the subsequent native provisioning and build acceptance is recorded in the
[2026-12-11 validation worklog](../../docs/worklog/20261211-fedora-asahi-embedded-validation.md).

## Workstation dependencies

From a fresh terminal without ESP-IDF active, in `workstation/installers`,
run the optional Asahi setup after the base restore:

```bash
./fedora-asahi-bootstrap.sh --only build,runtimes,embedded
./fedora-asahi-bootstrap.sh --check --only embedded
```

`embedded` uses the optional package manifest, the same fwup plugin source
and Mise tool specs as LMDE full (`fwup`, `rebar`, `pipx:esptool`,
`pipx:platformio`), and adds the desktop account to `dialout` if needed. It
requires the native build packages, jq and the bootstrap's Mise Python 3.12.
Existing plugin sources are not replaced. The default restore does not
select this section. If adding it to an already configured host, use
`--only embedded` to avoid reapplying language runtime defaults.

On LMDE, use the existing full profile (not lightweight):

```bash
./lm-bootstrap.sh --only apt,mise
./lm-bootstrap.sh --check --only apt,mise
```

The full profile already manages the embedded Mise tools. Its package
manifest includes the native fwup dependencies and serial/build utilities.
If needed, add your account to the distribution's existing serial group:

```bash
sudo usermod -aG dialout "$USER"
```

After a group change, log out and back in (or reboot); verify with `id -Gn`.
Do not make serial devices world-writable, disable ModemManager, or install
custom udev rules without a demonstrated need.

## Nerves

The shared `~/.default-mix-commands` includes Hex, local Rebar and
`nerves_bootstrap`. Mix archives are specific to the selected Elixir/Mise
installation. After selecting a project-local runtime, check its archive list
and install any missing archives in that same environment. For example:

```bash
mise use erlang@29.0.5 elixir@1.20.5-otp-29
mise exec -- mix local.hex --force
mise exec -- mix local.rebar --force
mise exec -- mix archive.install hex nerves_bootstrap --force
mise exec -- mix archive
```

Keep the host Erlang/OTP version compatible with the selected Nerves system.
The Fedora Asahi RPi4 application smoke test used OTP 29.0.5 and Elixir
1.20.5-otp-29 in the project, without changing the global OTP 28/Elixir 1.19
environment. It used Nerves 1.15.2 and `nerves_system_rpi4` 2.2.5.
Nerves downloads its own cross-compilers and system artifacts (normally
under `${XDG_DATA_HOME:-$HOME/.local/share}/nerves/artifacts` on the tested
host). Do not provision a global cross-compiler or delete caches as part of
workstation restore. A full custom Nerves system build is a separate task.

## Custom Nerves systems

Application builds use the normal embedded setup. For full custom systems,
install additional host packages explicitly:

```bash
# LMDE / Debian
./debian/nerves-deps-install.sh
./debian/nerves-deps-install.sh --check
# Fedora Asahi (dependency install and --check verified;
# full custom system build pending)
./fedora/nerves-deps-install.sh
./fedora/nerves-deps-install.sh --check
```

Both use distribution Python (`/usr/bin/python3`) for import checks, not
Mise Python. For the optional upstream multi-system workspace only, run
`./user/nerves-setup.sh` from the desired runtime environment; set
`NERVES_PROJECTS_DIR` to choose the checkout parent. A standalone custom
system project does not need that clone. See the
[upstream build guide](https://nerves.hexdocs.pm/building-systems.html).
Allow at least 128 GB free for full builds and check project OTP compatibility.

## ESP-IDF

Install EIM explicitly on LMDE or Fedora Asahi (normal user):

```bash
./eim-install.sh
./eim-install.sh --check
eim list
```

The CLI installer uses a signed upstream package repository, verifies the
published Espressif key fingerprint, and preserves an existing working EIM.
It refuses conflicting repository files and never installs or selects an SDK.
If a legacy repository or rotated signing key is detected, review it manually.
The check verifies the CLI, not its package origin or SDK readiness.
See the [official EIM guide](https://docs.espressif.com/projects/idf-im-ui/en/latest/).
Choose the SDK version and targets required by each project with `eim wizard`;
inspect the registered versions with `eim list` and use `eim shell <version>`
when the project requires that SDK. Do not activate globally.

The 2026-12-11 Fedora Asahi validation used EIM-managed ESP-IDF v5.5.4
for ESP32-S3 builds; see the validation worklog linked above. The manual Git
installation below remains valid for existing checkouts. There is no need to
migrate a working SDK.

Install a version required by the project using Espressif's official
repository and installer. For the tested 5.5.5 release on Fish, when the
checkout does not already exist:

```fish
mkdir -p ~/esp
cd ~/esp
git clone --branch v5.5.5 --recursive https://github.com/espressif/esp-idf.git esp-idf-v5.5.5
cd esp-idf-v5.5.5
./install.fish esp32,esp32s3,esp32c3,esp32c5,esp32c6
```

Activate only in an ESP32 project terminal:

```fish
source ~/esp/esp-idf-v5.5.5/export.fish
idf.py --version
```

Use `export.sh` in Bash. No global PATH or shell startup changes are needed.
`idf.py` not being on PATH in a fresh terminal is normal. The SDK owns its
Python environment, esptool, OpenOCD and cross-compilers; these are distinct
from the standalone Mise esptool and PlatformIO packages. Do not mix them.

## AtomVM and PlatformIO

Use a project-specific AtomVM checkout and the compatible ESP-IDF release.
For the tested AtomVM `v0.7.0-beta.0`, first build native AtomVM with OTP 28
and Elixir 1.19 in the top-level `build/` directory in a fresh terminal
without ESP-IDF active. This generates the Elixir boot library used by the
ESP32 build. Follow the
[release-specific build instructions](https://github.com/atomvm/AtomVM/blob/v0.7.0-beta.0/doc/src/build-instructions.md).
For native tests, use AtomVM's own test runners, not CTest. `socat` is included
in the Linux embedded package lists for serial distribution tests. LMDE full
includes `libmbedtls-dev`; check compatibility with the selected AtomVM release.
A Fedora Asahi run also built `release-0.7` at `e2cacc99` natively and for
ESP32-S3 with Elixir support. Its native runtime suite passed after applying
a local test-only zlib portability change (`efdded66`); upstream publication
of that change has not been confirmed. See the 2026-12-11 validation worklog.

PlatformIO manages its own SDK/toolchains. Use `pio run` in the project;
no globally active ESP-IDF environment is required. The fresh ESP32-S3
ESP-IDF sample compiled on Asahi using `espressif32@9.0.0`.

## Verification

From a fresh login terminal:

```bash
dotfiles-doctor --embedded --verbose
```

The doctor reports CLI versions, registered EIM SDKs, Nerves Bootstrap,
native build tools, host page size (when available) and active group membership.
These are advisory, not proof of firmware builds or hardware readiness. For those,
use the upstream sample builds and an explicitly selected spare test board.
Use `lsusb`, `tio --list`, and `esptool --port /dev/ttyACM0 flash-id` (verify
the port first; this opens/resets the device but does not write flash).
Prefer `/dev/serial/by-id/` when it uniquely identifies a connected device.
The bootstrap and doctor never flash firmware or reset hardware.
