# Phase 10 — Application Deployment

Sample applications demonstrate the full GitOps path. Each app includes Dockerfile, Helm chart (Deployment, Service, Ingress, ConfigMap, Secret, PVC, HPA, PDB, NetworkPolicy), and values.

## Applications

| App | Path | Port | Notes |
|-----|------|------|-------|
| Spring Boot | `platform/apps/spring-boot/` | 8080 | JVM microservice |
| React | `platform/apps/react/` | 80 | Static NGINX frontend |
| NGINX | `platform/apps/nginx/` | 80 | Baseline web |
| Node.js | `platform/apps/nodejs/` | 3000 | Express API |
| Flask | `platform/apps/flask/` | 5000 | Python API |

## Common pattern

1. Build image in GitLab CI
2. Push to `registry.corp.local/apps-<env>/<app>:<tag>`
3. Update `image.tag` in values via CI commit
4. Argo CD syncs Helm chart

## Chart resources (each app)

- `Deployment` — probes, resources, securityContext
- `Service` — ClusterIP
- `Ingress` — host under `*.apps.corp.local`
- `ConfigMap` — non-sensitive config
- `Secret` / SealedSecret — credentials
- `PersistentVolumeClaim` — where stateful demo data needed
- `HorizontalPodAutoscaler` — CPU-based
- `PodDisruptionBudget` — availability during drains
- `NetworkPolicy` — deny by default, allow Ingress + DNS

Deploy via Argo CD Applications in `platform/argocd/applications/`.

Proceed to [Phase 11 — GitLab CI/CD](11-gitlab-ci.md).
