# Phase 5 — Harbor Deployment

Harbor is the **system of record for OCI images** inside the air-gap. All nodes, runners, and workloads pull exclusively from Harbor.

## 5.1 Why Harbor

| Capability | Benefit in air-gap |
|------------|--------------------|
| Projects + RBAC | Separate `platform`, `apps-dev`, `apps-prod` |
| Robot accounts | Non-human CI/CD credentials |
| Retention + GC | Controls disk growth when Internet cleanup is unavailable |
| Vulnerability scanning | Trivy online DB can be mirrored offline |
| Replication | Optional promote between Harbor instances (prod DR site) |

## 5.2 Install (Helm)

```bash
./platform/scripts/install/install-harbor.sh
# or
helm upgrade --install harbor corp/harbor \
  --namespace harbor --create-namespace \
  -f platform/helm/values/harbor-prod.yaml
```

Key values live in `platform/helm/values/harbor-prod.yaml`.

## 5.3 TLS

- Terminate TLS at Ingress using cert-manager `Certificate` for `registry.corp.local`
- Trust the same CA on all nodes (Phase 2)
- Optionally enable Harbor internal TLS between core components for defense in depth

## 5.4 Storage

| Component | Backend | Recommendation |
|-----------|---------|----------------|
| Registry blobs | PVC or MinIO (S3) | MinIO for multi-node durability |
| Database | Internal PostgreSQL PVC or external | External for HA |
| Redis | Internal / external | External for HA |
| Jobservice / chartmuseum | PVC | Fast SSD |

## 5.5 Authentication

- Local admin only for break-glass
- Integrate OIDC/LDAP with internal IdP when available
- Prefer robot accounts for CI and node pull secrets

## 5.6 Robot accounts

| Robot | Permissions | Used by |
|-------|-------------|---------|
| `platform+importer` | push + pull on `platform` | Offline import scripts |
| `ci+gitlab-runner` | push/pull on app projects | Pipelines |
| `runtime+pull` | pull-only | imagePullSecrets |

## 5.7 Projects

Create: `library`, `platform`, `apps-dev`, `apps-staging`, `apps-prod`, `helm-charts` (if OCI helm).

## 5.8 Retention, replication, GC

- Retention: keep last N tags / N days per project
- Replication: optional to DR Harbor over internal WAN
- Garbage collection: schedule during maintenance windows

## 5.9 Backup / restore

1. Backup Harbor database + Redis password secrets
2. Backup MinIO/PVC blob store
3. Backup Harbor Helm values and certificates
4. Validate restore in non-prod first

Scripts: `platform/scripts/backup/backup.sh` (component `harbor`) and `restore.sh`.

Proceed to [Phase 6 — GitLab](06-gitlab.md).
