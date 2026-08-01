# Phase 3 — Folder Structure

This repository uses a single `platform/` root so automation, manifests, and runbooks travel together through air-gap transfer and GitOps promotion.

## 3.1 Enterprise layout

```text
platform/
├── docs/                      # Phased implementation guide (this documentation)
├── gitlab/
│   └── ci/                    # Reusable CI templates and sample .gitlab-ci.yml
├── argocd/
│   ├── applications/          # Application manifests
│   ├── applicationsets/       # ApplicationSet generators
│   └── projects/              # AppProject RBAC boundaries
├── helm/
│   ├── charts/                # Vendored / mirrored chart .tgz + chart-list
│   ├── values/                # Environment-specific values for platform charts
│   └── repo/                  # Scripts/config for internal Helm repo hosting
├── scripts/
│   ├── offline/               # download/export/import for air-gap
│   ├── install/               # idempotent installers
│   ├── backup/                # backup/restore helpers
│   ├── validation/            # health and verify scripts
│   └── ops/                   # upgrade/rollback/cleanup
├── certs/                     # CA bundles, CSR helpers (NO private keys in Git)
├── images/                    # image lists, digests, checksums
├── registry/                  # Harbor project/robot definitions
├── backup/                    # backup schedules, Velero manifests
├── runbooks/                  # operational runbooks
├── automation/                # wrappers / Makefiles / orchestration helpers
├── terraform/                 # optional infra-as-code for VMs / DNS / LB
├── ansible/                   # OS + cluster + platform playbooks
├── apps/                      # sample applications (code + charts)
├── configs/                   # HAProxy, MetalLB, Cilium, Ingress, CoreDNS
├── monitoring/                # dashboards, alerts, values
└── security/                  # Kyverno, NetworkPolicy, Falco, Trivy, PSS
```

## 3.2 Conventions

| Path | Commit to Git? | Notes |
|------|----------------|-------|
| `docs/`, `scripts/`, `ansible/`, manifests | Yes | Primary deliverables |
| `certs/*.crt` / CA bundles | Yes (public only) | Never commit private keys or `.key` files |
| `images/*.tar` | No | Too large; transfer via offline media; keep lists/digests in Git |
| `helm/charts/*.tgz` | Optional | Prefer internal Helm repo; Git may store checksums |
| SealedSecret ciphertext | Yes | Encrypted blobs are safe |
| Plain Secrets | No | Use Sealed Secrets / External Secrets |

## 3.3 Environment overlays

Prefer values files named by environment:

```text
platform/helm/values/
├── harbor-prod.yaml
├── gitlab-prod.yaml
├── argocd-prod.yaml
├── monitoring-prod.yaml
└── ...
```

Argo CD Applications reference these paths so promotion is a Git commit, not a manual `helm upgrade` on the cluster.

## 3.4 Why this structure

- **Separation of concerns:** install automation ≠ application GitOps ≠ runbooks
- **Air-gap friendly:** offline scripts and image lists live beside installers
- **Auditability:** platform changes reviewable via MR in GitLab
- **Idempotency:** scripts assume they may re-run against an existing cluster

Proceed to [Phase 4 — Offline Repository Preparation](04-offline-preparation.md).
