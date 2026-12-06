# Linux embedded development

Use native Linux packages and Mise for workstation tools. Keep SDKs, AtomVM
source, Nerves systems/toolchains, and PlatformIO framework packages under
their respective upstream or project version management. The tested Fedora
Asahi host is the M1 Pro/aarch64, 16 KiB page-size workstation; the LMDE
ThinkPad is the existing x86-64 reference environment. The exact experimental
versions and limitations are in the
[worklog](../../docs/worklog/20261206-fedora-asahi-embedded.md).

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
installation; check `mix archive`, and when missing run:

```bash
mix local.hex --force
mix local.rebar --force
mix archive.install hex nerves_bootstrap --force
```

Keep the host Erlang/OTP version compatible with the selected Nerves system.
For the tested RPi4 example, OTP 29.0.5 and Elixir 1.20.2-otp-29 were selected
in the project, without changing the global OTP 28/Elixir 1.19 environment.
Nerves downloads its own cross-compilers and system artifacts (normally
under `${XDG_DATA_HOME:-$HOME/.local/share}/nerves/artifacts` on the tested
host). Do not provision a global cross-compiler or delete caches as part of
workstation restore. A full custom Nerves system build is a separate task.

## ESP-IDF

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
For native tests, use AtomVM's own test runners, not CTest. `socat` is needed
for serial distribution tests; install it separately if running those tests
on a host without it. Native AtomVM on LMDE may need `libmbedtls-dev`; verify
compatibility with the selected AtomVM version before installing.

PlatformIO manages its own SDK/toolchains. Use `pio run` in the project;
no globally active ESP-IDF environment is required. The fresh ESP32-S3
ESP-IDF sample compiled on Asahi using `espressif32@9.0.0`.

## Verification

From a fresh login terminal:

```bash
dotfiles-doctor --embedded --verbose
```

The doctor checks CLI versions and active group membership, not actual
firmware builds, SDK installation or hardware communication. For the latter,
use the upstream sample builds and an explicitly selected spare test board.
Use `lsusb`, `tio --list`, and `esptool --port /dev/ttyACM0 flash-id` (verify
the port first; this opens/resets the device but does not write flash).
Prefer `/dev/serial/by-id/` when it uniquely identifies a connected device.
The bootstrap and doctor never flash firmware or reset hardware.
