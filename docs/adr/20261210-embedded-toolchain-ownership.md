# Keep embedded SDKs project-owned

Date: 2026-12-10

## Decision

Use native distribution packages for host dependencies and the signed vendor
repository for optional EIM CLI installation. Keep ESP-IDF installation and
selection, AtomVM revisions, Nerves artifacts and OTP compatibility under
project control. Preserve existing SDK and EIM installations.

Keep custom Nerves system dependencies separate from application provisioning.
Do not change macOS, the lightweight LMDE profile, default Fedora sections,
global SDK activation or USB policy. Use distro Python for distro modules.

EIM package installation is explicit and fails closed on an unexpected key or
conflicting repository configuration. Its check reports CLI availability, not
package origin. An existing functional EIM (including a manual install) is
acceptable. A signing-key rotation needs review rather than silent replacement.

## Verification

Offline checks cover conflicting files, signing-key validation and duplicate
repository detection. Live package availability, EIM repository installation,
ARM64 custom Nerves builds and firmware deployment require acceptance on the
two target workstations.
