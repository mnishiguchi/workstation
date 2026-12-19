# Local workstation maintenance; no provisioning during checks.
default:
    @just --list

check:
    git diff --check
    bash tests/bash_prompt_test.sh
    bash tests/shell_health_test.sh
    bash tests/workstation_migration_test.sh
    bash tests/doctor_test.sh
    bash tests/blesh_install_test.sh
    bash installers/test/lm-bootstrap-profile.sh
    bash installers/test/fedora-asahi-bootstrap.sh
    bash installers/test/macos-bootstrap.sh

install:
    bash install.sh

install-blesh:
    bash installers/user/blesh-install.sh

doctor:
    bash bin/dotfiles-doctor

snapshot:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p "$HOME/Downloads"
    output="$HOME/Downloads/workstation-$(date +%Y%m%d-%H%M%S).tar.gz"
    git archive --format=tar.gz --prefix=workstation/ --output="$output" HEAD
    printf '%s\n' "$output"
