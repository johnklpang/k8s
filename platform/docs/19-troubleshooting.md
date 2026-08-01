# Phase 19 — Troubleshooting Guide

## Pod Pending

**Symptoms:** `kubectl get pods` shows `Pending`.

**Checks:**
```bash
kubectl describe pod <pod> -n <ns>
kubectl get nodes -o wide
kubectl get pvc -n <ns>
```

**Common causes:** insufficient CPU/RAM; PVC Pending (no StorageClass/volume); node selectors/taints; PVC zone mismatch.

## ImagePullBackOff

**Checks:**
```bash
kubectl describe pod <pod> -n <ns> | sed -n '/Events/,$p'
# On node:
sudo ctr -n k8s.io images pull registry.corp.local/<image>
```

**Causes:** wrong tag; Harbor auth missing; CA not trusted; NetworkPolicy blocking; image never imported.

## CrashLoopBackOff

```bash
kubectl logs <pod> -n <ns> --previous
kubectl get cm,secret -n <ns>
```

**Causes:** bad config, missing secret keys, DB not ready, wrong FS permissions (securityContext).

## Helm failures

```bash
helm -n <ns> history <release>
helm -n <ns> get values <release>
```

Use `helm upgrade --install` idempotently; fix values; avoid manual resource edits that drift from Helm ownership.

## Argo CD Sync Failed

- Repo credentials / CA trust
- Invalid manifests
- RBAC denied in AppProject
- Health check failure

```bash
argocd app get <app>
kubectl -n argocd logs deploy/argocd-repo-server
```

## Runner Offline

- Token invalid/expired
- Runner cannot reach `gitlab.corp.local`
- Helper image pull failures
- Insufficient RBAC to spawn job pods

## Registry authentication

Verify robot account, project membership, secret `.dockerconfigjson`, and SA `imagePullSecrets`.

## DNS / Certificate / Ingress failures

```bash
dig +short gitlab.corp.local @<dns>
kubectl -n ingress-nginx get pods,svc
kubectl get certificate -A
kubectl describe certificate <name> -n <ns>
```

## Storage / RBAC failures

- `kubectl get sc,pv,pvc -A`
- `kubectl auth can-i` as the ServiceAccount

Related runbooks: `platform/runbooks/`.
