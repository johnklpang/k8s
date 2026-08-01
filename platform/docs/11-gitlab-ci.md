# Phase 11 — GitLab CI/CD

Production pipeline template: `platform/gitlab/ci/.gitlab-ci.yml` and reusable includes under `platform/gitlab/ci/templates/`.

## Stages

| Stage | Purpose |
|-------|---------|
| `lint` | YAML/Helm/Dockerfile lint |
| `build` | Build OCI image (Kaniko/Buildah) |
| `test` | Unit/integration tests |
| `scan` | Trivy filesystem + image scan (offline DB) |
| `package` | `helm package` / chart lint |
| `push` | Push image to Harbor |
| `update-gitops` | Bump image tag in GitOps repo |
| `notify` | Optional webhook/email |
| `rollback` | Manual job to revert GitOps tag |

## Flow vs Argo CD

CI **does not** apply manifests to the cluster. CI only:

1. Publishes an image
2. Commits desired tag to Git
3. Optionally triggers Argo CD refresh via API

This preserves Git as the source of truth and reduces CI privilege scope.

## Required CI variables

| Variable | Type | Description |
|----------|------|-------------|
| `HARBOR_REGISTRY` | Variable | `registry.corp.local` |
| `HARBOR_USER` / `HARBOR_PASSWORD` | Masked | Robot credentials |
| `GITOPS_REPO_URL` | Variable | GitOps repository |
| `GITOPS_TOKEN` | Masked | Token with write access to values |
| `TRIVY_SEVERITY` | Variable | e.g. `HIGH,CRITICAL` |

Proceed to [Phase 12 — Automation Scripts](12-automation-scripts.md).
