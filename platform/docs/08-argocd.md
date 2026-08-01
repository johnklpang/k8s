# Phase 8 — Argo CD

Argo CD continuously reconciles desired state from GitLab into Kubernetes.

## 8.1 Install

```bash
./platform/scripts/install/install-argocd.sh
```

Values: `platform/helm/values/argocd-prod.yaml`.

## 8.2 Projects (AppProject)

Define projects that limit which repos, namespaces, and cluster resources an application team may touch. Example: `platform/argocd/projects/apps-prod.yaml`.

## 8.3 Applications & ApplicationSets

- **Application**: one app, one source, one destination
- **ApplicationSet**: generate many apps (per folder, per cluster, per tenant)

Manifests: `platform/argocd/applications/`, `platform/argocd/applicationsets/`.

## 8.4 Repositories

Register private GitLab repos with deploy tokens or SSH keys stored as Secrets. Disable anonymous access.

## 8.5 RBAC & SSO

- Map internal OIDC groups to Argo CD RBAC CSV
- Break-glass local admin only

## 8.6 TLS & private GitLab

- Ingress `argocd.corp.local` with internal cert
- Configure repo-server to trust internal CA (`argocd-tls-certs-cm` / custom CA volume)

## 8.7 Sync policies

| Policy | Recommendation |
|--------|----------------|
| Auto sync | Enable for non-prod; controlled for prod |
| Self heal | Enable to revert manual drift |
| Prune | Enable with care; protect critical resources |
| Retry | Exponential backoff |

## 8.8 Health checks / offline

- Custom health for Helm hooks if needed
- No plugin downloads from Internet; vendor CMP plugins if used

Proceed to [Phase 9 — Helm Repository](09-helm-repository.md).
