# Repository guidance

Read the [workstation philosophy](docs/workstation-philosophy.md), the
[relevant platform guide](docs/README.md#setup), and the implementation.
Keep changes scoped, preserve user configuration, and keep provisioning in
`installers/`. Run focused tests and record live findings in
[`docs/worklog/`](docs/worklog/).

## Commit messages and pull requests

Follow the conventions used by upstream Nerves repositories.

- Write concise English subjects in the imperative mood.
- Do not use Conventional Commits prefixes such as `feat:`, `fix:`, `docs:`, or `chore:`.
- Do not end subjects with a period.
- When necessary, use a commit body to explain motivation, constraints, and compatibility implications.
- Apply the same conventions to pull request titles and squash merge commits.
- Preserve existing commit history.

Examples:

- `Add temporary-file cleanup utility`
- `Fix Cinnamon screen lock shortcut`
- `Update embedded development dependencies`
- `Simplify workstation provisioning`
- `Document Fedora Asahi setup`
