# Phase 16 — Security Hardening

## Controls

| Control | Implementation |
|---------|----------------|
| Pod Security Standards | Namespace labels `restricted`/`baseline` |
| RBAC | Least privilege Roles/ClusterRoles |
| Policy | Kyverno policies (OPA Gatekeeper optional) |
| Network | Default-deny NetworkPolicies per namespace |
| TLS | cert-manager + internal CA everywhere |
| Secrets at rest | KMS/encryption config for Secrets; Sealed Secrets in Git |
| Image signing | Cosign signatures stored in Harbor |
| Scanning | Trivy in CI + Harbor scanner (offline DB) |
| Runtime | Falco rules + alerts |
| Audit | API server audit logs to OpenSearch/Loki |

Manifests: `platform/security/`.

## Best practices

1. No privileged pods unless exception ticket + Kyverno policy exception
2. Drop all capabilities; runAsNonRoot
3. Read-only root filesystem where possible
4. Separate admins vs developers vs CI robots
5. Rotate robot credentials and deploy tokens on a schedule
6. Disable anonymous Argo CD / Kubernetes Dashboard access

Proceed to [Phase 17 — Backup & DR](17-backup-dr.md).
