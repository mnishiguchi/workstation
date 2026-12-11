# Fedora Asahi native embedded validation - 2026-12-11

## Host and scope

Fedora Asahi Remix 45 KDE prerelease on an M1 Pro MacBook Pro, native
`aarch64`, with 16 KiB memory pages. The workstation checkout was on
`feat/embedded-installers` at `f3960a6` (`fix(fedora): recognize RPM
capability providers in dependency checks`).

This follow-up validates the Fedora Asahi provisioning path, ESP-IDF 5.5.4,
AtomVM at a pinned `release-0.7` commit, and a Raspberry Pi 4 Nerves
application firmware build. Builds were native on the ARM64 host. No firmware
was flashed, no device was booted, and no full custom Nerves/Buildroot system
was built. The earlier LMDE x86-64 reference work is recorded separately;
this log does not represent a fresh LMDE rerun.

## Workstation provisioning

- `./installers/fedora-asahi-bootstrap.sh --check --only embedded` reported
  the 17 embedded native packages, Mise fwup plugin, requested Mise tools,
  `dialout` membership, and managed state ready. Fedora's prerelease notice
  and Mise's available-update notice were advisory.
- `./installers/fedora/nerves-deps-install.sh` installed the listed host
  dependencies and verified the required system-Python imports. The first
  `--check` reported `wget` missing even though `/usr/bin/wget` was present:
  Fedora provided the `wget` capability through `wget2-wget`
  (`rpm -q --whatprovides wget`), not a package literally named `wget`.
- Commit `f3960a6` changed the package check to
  `rpm -q --quiet --whatprovides "$package"`. The subsequent Fedora Asahi
  check passed with `Nerves system dependencies are ready`.
- The first embedded doctor run found one unrelated managed-link mismatch:
  `~/.local/bin/image-share`. Running `./install.sh` reconciled the link;
  `./bin/dotfiles-doctor --embedded --verbose` then reported zero required
  failures and zero advisory warnings. It also reported the 16 KiB host page
  size, the selected EIM SDK, active `dialout` membership, and Nerves
  Bootstrap availability.

## EIM and ESP-IDF

EIM 0.23.4 was installed from the Fedora package repository. ESP-IDF v5.5.4
was installed for `esp32s3` with:

```bash
eim install -i v5.5.4 -t esp32s3
```

The initial EIM run downloaded the ESP-IDF source, submodules, and ARM64 tools,
but failed to retrieve `espidf.constraints.v5.5.txt` from Espressif. A direct
IPv4 `curl` download succeeded. Running `eim fix --path
"$HOME/.espressif/v5.5.4/esp-idf"` completed the Python environment setup,
created Fish activation scripts, and left `eim list` reporting v5.5.4 selected
and `[ok]`. The activation script reported ESP-IDF v5.5.4.

Observed host tools included CMake 3.30.2, Ninja 1.13.2, Xtensa GCC 14.2.0,
and the ESP-IDF Python 3.12.16 environment. EIM warned that it had no Ninja
download for `linux-arm64`; Fedora's native Ninja worked. OpenOCD udev-rule
installation was denied because the repair ran as a normal user; those rules
are only needed for non-root access to supported USB JTAG adapters. The
component synchronization also emitted `compote: No such command 'cooking'`,
but EIM completed the repair and the builds below succeeded. One tool-filter
log line mentioned v6.1.1 during the v5.5.4 repair; final `eim list` and
`idf.py --version` both confirmed v5.5.4. Treat these as observed EIM warnings,
not as evidence that the affected optional workflows work.

The ESP-IDF `hello_world` example was copied to a temporary directory,
configured for ESP32-S3, and built successfully (`528/528`). It generated
`hello_world.bin` (`0x277b0` bytes); the 1 MiB application partition had 85%
free. The bootloader image was also generated successfully.

## AtomVM

The isolated checkout used branch `release-0.7`, detached at
`e2cacc998f455ad66b1aa9e6391f7b32928cc38d`. Native CMake compilation succeeded.
`file build/src/AtomVM` identified a dynamically linked ARM aarch64 ELF
executable, and running the compiled `hello_world.avm` printed `hello_world`
and returned `ok`.

The first `./tests/test-erlang` run had one failure, `test_zlib_compress`;
the remaining tests reported `OK`. The host provided
`zlib-ng-compat-2.3.3-6.fc45.aarch64`, and the test executable linked to
`/lib64/libz.so.1`. The test compared `zlib:compress/1` output byte-for-byte
with a fixed stream produced by another Erlang implementation. The compressed
stream from Asahi was independently decompressed and matched the original
text, so the observed failure was an implementation-specific compressed-byte
comparison, not evidence that the output could not be decompressed.

A test-only portability change was committed locally as `efdded66` on
`fix/zlib-compression-test-portability`. It validates decompression of the
actual compressed bytes rather than requiring a particular compressor's
output representation. After applying it:

- The full AtomVM Erlang runtime suite ended with `Success.`
- `./tests/test-erlang test_zlib_compress` passed under AtomVM.
- `./tests/test-erlang -b test_zlib_compress` passed under Erlang/OTP.

The change modifies tests, not AtomVM production compression code. The commit
was made in the local AtomVM checkout; a push or upstream PR was not part of
this workstation validation.

AtomVM was then built for ESP32-S3 with Elixir support enabled using ESP-IDF
v5.5.4:

```bash
idf.py -DATOMVM_ELIXIR_SUPPORT=on set-target esp32s3
idf.py -DATOMVM_ELIXIR_SUPPORT=on build
```

The build completed (`1143/1143`) and generated `atomvm-esp32.bin`
(`0x186f20`, 1,601,312 bytes). The configured application partition was
`0x1c0000`, leaving `0x390e0` bytes (13%) free. The bootloader image was
`0x5130` bytes, with 37% of its allocated space free. The generated flash
arguments also referenced `elixir_esp32boot.avm`. No image was flashed.

## Nerves Raspberry Pi 4 application firmware

The initial Nerves application build correctly detected a host/target OTP
major-version mismatch: the global host used OTP 28 while the selected RPi4
system targeted OTP 29. The temporary project was given project-local Mise
tools, without changing the global runtime:

```bash
mise use erlang@29 elixir@1.20.5-otp-29
```

The selected versions were Erlang/OTP 29.0.5 and Elixir 1.20.5. The
`nerves_bootstrap` Mix archive was not installed in this Elixir installation,
so version 1.17.4 was installed with
`mise exec -- mix archive.install hex nerves_bootstrap`. This confirms that
Mix archives must be checked and installed for the selected Elixir/Mise
installation; an archive installed under another Elixir version is not
implicitly shared.

The temporary `hello_nerves` project resolved Nerves 1.15.2,
`nerves_system_rpi4` 2.2.5, and the aarch64 Nerves toolchain 15.3.1. It reused
prebuilt Nerves system and toolchain artifacts from the local cache. The
`mix firmware` task completed and generated:

`_build/rpi4_dev/nerves/images/hello_nerves.fw` (approximately 45 MB).

`fwup -i "$fw" -m` successfully read metadata identifying product
`hello_nerves`, version `0.1.0`, platform `rpi4`, architecture `arm`, UUID
`3540d089-e60a-5e0e-416c-78dddadf8624`, and nickname `column-cushion`.
This verifies application firmware packaging with the prebuilt official
system; it does not verify a full custom Nerves system build or device boot.

## Commits and follow-up

- Workstation dependency-check fix: `f3960a6` (present on
  `feat/embedded-installers`).
- AtomVM zlib test portability fix: `efdded66` (local AtomVM branch;
  upstream publication not verified).

## Acceptance

- [x] Fedora Asahi embedded bootstrap check.
- [x] Fedora Nerves host dependencies installed and `--check` passed.
- [x] RPM capability-provider check corrected for Fedora's `wget2-wget`.
- [x] Embedded doctor reported zero required failures and zero advisory
      warnings after reconciling managed links.
- [x] EIM 0.23.4 and ESP-IDF v5.5.4 installed, repaired, selected, and
      activated on Fish.
- [x] ESP-IDF ESP32-S3 `hello_world` firmware compiled.
- [x] AtomVM native aarch64 build and AVM Hello World execution passed.
- [x] AtomVM runtime regression suite passed after the test-only zlib fix;
      isolated AtomVM and Erlang/OTP compression tests both passed.
- [x] AtomVM ESP32-S3 firmware compiled with Elixir support.
- [x] Nerves RPi4 application firmware built and its fwup metadata inspected.
- [ ] Full custom Nerves/Buildroot system build on Fedora Asahi.
- [ ] Flash and boot firmware on explicitly selected test hardware.
- [ ] Verify non-root USB JTAG access and OpenOCD udev rules if that workflow
      is needed.
- [ ] Validate the AtomVM zlib test change on a traditional-zlib host and
      submit or otherwise publish the upstream contribution.

No firmware was flashed, no device was reset, and no hardware runtime result
is claimed by this worklog.
