# Repository guidance

Follow [Workstation Philosophy](docs/workstation-philosophy.md): native first,
consistent workflows, minimal complexity. Read the relevant platform guide
and existing implementation before making changes. Keep changes scoped to the
requested platform and preserve working behavior on the other platforms.
Separate verified behavior from proposed experiments; test drift detection,
installation and idempotency where applicable. Never silently replace user
configuration or remove installed tools merely to achieve uniformity.

Keep user configuration, reusable commands, snippets, and advisory diagnostics
at the root. Keep system installation, package manifests, desktop integration,
and restore in `installers/`. Preserve shared snippet data independently of
launcher UI. Run focused tests in `tests/` and the provisioning checks in
`installers/test/`, including `(cd installers && ./test/lint.sh)` when editing
provisioning scripts. Record live platform verification and limitations in
the [worklogs](docs/README.md).
