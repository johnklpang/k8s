# Phase 12 — Automation Scripts

All scripts live under `platform/scripts/` and share `platform/scripts/lib/common.sh` for logging, retries, and validation.

## Script inventory

| Script | Path |
|--------|------|
| `cluster-install.sh` | `scripts/install/` |
| `install-gitlab.sh` | `scripts/install/` |
| `install-argocd.sh` | `scripts/install/` |
| `install-runner.sh` | `scripts/install/` |
| `install-harbor.sh` | `scripts/install/` |
| `install-monitoring.sh` | `scripts/install/` |
| `create-namespace.sh` | `scripts/install/` |
| `create-registry-secret.sh` | `scripts/install/` |
| `download-images.sh` | `scripts/offline/` |
| `download-helm.sh` / `download-charts.sh` | `scripts/offline/` |
| `export-images.sh` | `scripts/offline/` |
| `backup.sh` / `restore.sh` | `scripts/backup/` |
| `upgrade.sh` / `rollback.sh` | `scripts/ops/` |
| `health-check.sh` / `cleanup.sh` / `verify-install.sh` | `scripts/validation/` + `ops/` |

## Engineering requirements (enforced)

- `set -euo pipefail`
- Colored logging (`INFO`/`WARN`/`ERROR`)
- Retries for `kubectl`/`helm` flaky calls
- Preflight validation (binaries, kubecontext, disk)
- Idempotent `helm upgrade --install` patterns
- Exit codes non-zero on failure

Proceed to [Phase 13 — Ansible](13-ansible.md).
