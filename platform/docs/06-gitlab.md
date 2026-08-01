# Phase 6 — GitLab Deployment

GitLab CE provides SCM, CI coordination, container registry alternative (optional), and MR workflows. In this architecture **Harbor is the primary OCI registry**; GitLab focuses on Git + CI.

## 6.1 Design choices

| Decision | Choice | Why |
|----------|--------|-----|
| Chart | Official GitLab Helm chart | Supported, componentized |
| Registry | Prefer Harbor | Better enterprise registry features |
| Object storage | MinIO | Artifacts, LFS, backups, uploads |
| DB / Redis / Gitaly | Chart bundled initially | Simpler air-gap bootstrap; externalize for scale |
| Ingress | NGINX + cert-manager | Consistent platform edge |

**HA considerations:** For true HA, externalize PostgreSQL, Redis, and Gitaly (or Gitaly Cluster). Bundled mode is acceptable for mid-size air-gap platforms with strong backup/restore.

## 6.2 Install

```bash
./platform/scripts/install/install-gitlab.sh
```

Values: `platform/helm/values/gitlab-prod.yaml`.

## 6.3 Required configuration areas

### Ingress & TLS

- `gitlab.corp.local` with internal CA certificate
- Websockets enabled for interactive components as needed

### PVC / storage

| Component | Storage |
|-----------|---------|
| Gitaly | Large SSD PVC (repos) |
| PostgreSQL | SSD PVC |
| Redis | modest PVC |
| MinIO buckets | artifacts, lfs, uploads, packages, backups |

### Runner integration

Register runners against internal URL only (Phase 7).

### SMTP / LDAP / OIDC

- SMTP → internal relay for notifications
- LDAP/OIDC → internal IdP; disable public providers

### Offline mode

- Disable usage ping / version check
- Point any dependency images to Harbor
- Ensure `external_url` is HTTPS internal name

## 6.4 Backup & restore

Daily `gitlab-backup` to MinIO plus Velero for PVCs. Document restore RTO/RPO in runbooks.

```bash
./platform/scripts/backup/backup.sh --component gitlab
./platform/scripts/backup/restore.sh --component gitlab --id <backup-id>
```

## 6.5 Post-install

1. Root password from secret
2. Create groups: `platform`, `apps`
3. Seed CI variables: `HARBOR_USER`, `HARBOR_PASSWORD` (masked), `ARGOCD_*` as needed
4. Mirror sample apps into GitLab projects

Proceed to [Phase 7 — GitLab Runner](07-gitlab-runner.md).
