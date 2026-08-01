# Phase 7 — GitLab Runner

## 7.1 Executor choice

| Executor | When to use | Air-gap note |
|----------|-------------|--------------|
| **Kubernetes** (recommended) | Isolation, scale, no Docker socket | Helper + build images from Harbor |
| Docker | Simple VMs | Avoid mounting `/var/run/docker.sock` in prod |

This guide uses the **Kubernetes executor**.

## 7.2 Install

```bash
./platform/scripts/install/install-runner.sh
```

Values: `platform/helm/values/gitlab-runner-prod.yaml`.

## 7.3 Registration

1. Create runner token in GitLab (group or instance)
2. Store token in Kubernetes Secret
3. Helm chart registers runner on start

## 7.4 RBAC

Runner ServiceAccount needs permissions to create job pods/secrets/configmaps in allowed namespaces only. Avoid cluster-admin.

## 7.5 Secrets & PVC

- Registration token / authentication token Secret
- `imagePullSecrets` for Harbor
- Cache PVC or MinIO distributed cache for dependencies

## 7.6 Concurrency & autoscaling

- Set `concurrent` based on worker capacity
- Use Kubernetes autoscaling of runner job pods; protect platform nodes with taints/tolerations if needed
- Separate runners for `platform` vs `apps-prod` with tags

## 7.7 Offline images

All of these must come from Harbor:

- Runner manager image
- Helper image
- Build base images (`maven`, `node`, `python`, `docker:dind` if used)

For Kaniko or Buildah builds, mirror those images too (preferred over DinD in locked-down clusters).

Proceed to [Phase 8 — Argo CD](08-argocd.md).
