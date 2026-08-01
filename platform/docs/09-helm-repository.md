# Phase 9 — Internal Helm Repository

## 9.1 Purpose

Air-gapped clusters must not call `https://charts.bitnami.com` or similar. Host an internal Helm repo (HTTP(S) or OCI in Harbor).

## 9.2 Packaging & index

```bash
helm package ./mychart -d /var/www/helm
helm repo index /var/www/helm --url https://helm.corp.local --merge /var/www/helm/index.yaml
```

## 9.3 Versioning

- SemVer charts (`1.2.3`)
- AppVersion tracks container image version
- Never overwrite an existing chart version; publish a new version

## 9.4 Promotion

`dev` → `staging` → `prod` via GitOps commits updating values or chart version pins. Optionally use separate Helm repos per environment.

## 9.5 Rollback

- Helm history / Argo CD history
- Revert Git commit (preferred GitOps path)
- Keep previous chart versions available in the internal repo

Automation helpers: `platform/helm/repo/publish-chart.sh`.

Proceed to [Phase 10 — Applications](10-applications.md).
