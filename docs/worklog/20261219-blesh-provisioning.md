# 2026-12-19: Reproducible ble.sh provisioning

LMDE live results: Bash 5.2.37, ble.sh 0.4.0-devel4+15294275, attached,
19 abbreviations registered, login and tmux shell /usr/bin/bash.
Pin this revision, add a local receipt and read-only check, and expose the
installer through each platform bootstrap and the Justfile. Fish remains
available. The receipt records successful installation, not file integrity.
Native Fedora/macOS builds and interactive acceptance remain pending.
