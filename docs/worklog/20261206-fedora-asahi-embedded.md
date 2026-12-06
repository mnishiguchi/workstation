# Fedora Asahi embedded development — 2026-12-06

## Host and scope

16-inch M1 Pro MacBook Pro (2021), Fedora Asahi Remix 45 KDE prerelease,
aarch64, kernel `7.3.4-401.asahi.fc45.aarch64+16k`, 16 KiB pages. Native
GCC 16.2.1, CMake 4.3.0, Ninja 1.13.2, Mbed TLS 3.6.7 and Fedora's
zlib-ng compatibility development package 2.3.3. No Docker, x86 emulation,
custom compiler patches or 4 KiB kernel workarounds were needed for the
builds below. This is evidence about the tested versions, not every future
SDK or project.

## Observed results

| Experiment | Result |
| --- | --- |
| Nerves RPi4 application | Generated `.fw` with Nerves 1.15.2 / system_rpi4 2.2.5; native host toolchain downloaded by Nerves |
| Host OTP mismatch | OTP 28 initially failed against target OTP 29; project-local OTP 29.0.5 / Elixir 1.20.2-otp-29 fixed the build |
| ESP32 USB | Espressif 303a:1001 CDC ACM, dialout access and non-root `esptool flash-id` successful; C5 with 8 MB flash/8 MB PSRAM |
| ESP-IDF 5.5.5 | Official ARM64 tools installed, Fish activation and ESP32-C5/S3 Hello World builds successful |
| AtomVM 0.7.0-beta.0 | Native AArch64 executable and Hello World execution; S3/C5 Elixir-enabled images and boot library generated |
| AtomVM C5 image | 0x1af8b0 bytes in 0x1c0000-byte runtime partition (~4% free); 4 MB configured, physical C5 flash 8 MB |
| AtomVM runtime tests | 478 OK results, one `test_zlib_compress` failure (see below) |
| AtomVM library tests | estdlib, eavmlib and alisp passed; serial distribution via PTYs also exercised |
| PlatformIO | Core 6.2.0, `espressif32@9.0.0`, `framework-espidf@4.60101.0`, Xtensa GCC 15.2.0; fresh S3 firmware build succeeded |
| Pre-integration utility | 39 PASS, 1 FAIL, 1 SKIP (no USB device connected during final inventory) |

ESP-IDF commit `b774170ff46c393eeb5e495ea37936038d3f4f4f`; AtomVM commit
`8d3e051bce9652ac1d9f52ef32b0a5f8b5fc0d65`. Global Erlang 28.5 / Elixir
1.19.5-otp-28, Python 3.12.16, fwup 1.17.2, rebar3 3.28.0,
esptool 5.7.0 and tio 3.9. SDK and PlatformIO each used their own esptool.
Initial USB inventory was empty; a later report showed the USB host
controller and ESP32 enumerated without kernel or udev changes. The reason
for the initial absence was not established.

### Compression test exception

`test_zlib_compress` in the pinned AtomVM source compares compressed bytes
with a fixed reference stream. The failing byte stream in the log was
independently decoded with Python's `zlib.decompress` and matched the exact
original text. Different valid compressed streams are possible. Fedora's
zlib-ng compatibility library is the likely cause; linkage has not been
independently confirmed on the host. The failure is not evidence of corrupt
compression, nor proof that every compression operation works. Keep the
native library and record the failed assertion instead of modifying the
host or marking the suite completely green. CTest reported zero tests;
AtomVM's own runtime and library runners produced the results above.

## Restore policy

Add an opt-in `embedded` section to the existing Fedora bootstrap, a native
package manifest, and an opt-in advisory doctor check. Retain existing Mise
runtime choices and the LMDE full profile; add only observed Linux reference
build/serial package gaps to the full APT manifest. No change to the
lightweight or macOS restore. The shared Mix archive list already includes
Nerves Bootstrap. The SDK/source installation and project toolchains remain
outside global provisioning. `picocom` and `dfu-util` were installed during
the experiment but are not required by the verified workflows; keep them
optional. Avahi and ModemManager were already active, so do not change their
service settings as part of this work.

## Outstanding verification

The experiments compiled firmware and communicated with the ESP32 bootloader
but did not flash or run that firmware on hardware. Full custom Nerves
system compilation, clean-machine installer reproduction and live repeat
runs of the new managed section remain pending. The inventory establishes
package presence, not strict necessity for each individual package. No raw
logs containing local paths or device identifiers are committed.
