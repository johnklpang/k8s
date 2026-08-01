# Phase 4 — Offline Repository Preparation

Air-gap success depends on a repeatable **mirror → transfer → import → verify** pipeline. Perform downloads on a connected bastion, never from production cluster nodes.

## 4.1 Strategy overview

```mermaid
flowchart LR
  Net[Connected Bastion] -->|docker pull / helm pull| Stage[Staging Disk]
  Stage -->|docker save / tar| Media[Encrypted Offline Media]
  Media -->|sneakernet| AG[Air-Gap Bastion]
  AG -->|harbor import / helm repo| Harbor[Harbor + Helm Repo]
  Harbor --> Cluster[Kubernetes Nodes]
```

## 4.2 What to mirror

1. **OS packages** — containerd, kubeadm, kubelet, kubectl, helm, chrony, haproxy
2. **Container images** — every image referenced by platform Helm charts + sample apps
3. **Helm charts** — Harbor, GitLab, Argo CD, ingress-nginx, cert-manager, etc.
4. **Git repositories** — mirror upstream charts/repos into GitLab after it is online, or transfer bare repos
5. **Binaries** — `kubectl`, `helm`, `cosign`, `crane`/`oras`, `velero` CLI

## 4.3 Download container images

### Using Docker / nerdctl

```bash
# On connected bastion
./platform/scripts/offline/download-images.sh \
  --list platform/images/image-list.txt \
  --out /data/offline/images
```

The script performs `docker pull` (or `nerdctl pull`) for each entry and records digests.

### Using containerd (`ctr`)

```bash
ctr -n k8s.io images pull docker.io/library/nginx:1.27
ctr -n k8s.io images export nginx-1.27.tar docker.io/library/nginx:1.27
```

### Using `crictl` (node-local debugging)

`crictl` is primarily for runtime inspection. Prefer `ctr`/`nerdctl` for export workflows.

## 4.4 Save images as tar

```bash
./platform/scripts/offline/export-images.sh \
  --list platform/images/image-list.txt \
  --out /data/offline/images
# produces nginx-1.27.tar, sha256sums.txt
```

## 4.5 Download Helm charts

```bash
./platform/scripts/offline/download-helm.sh
./platform/scripts/offline/download-charts.sh
```

These scripts:

1. Add temporary upstream repos on the connected host
2. `helm pull` chart versions from `platform/helm/charts/chart-list.txt`
3. Generate `sha256sums.txt`
4. Optionally render `helm template` to extract image references for the image list

## 4.6 Export / import OCI artifacts

Harbor supports OCI. Prefer `oras` or `crane` for chart/image copy when available offline:

```bash
# Connected side
oras copy docker.io/bitnami/nginx:1.27 \
  registry.corp.local/library/nginx:1.27

# Or save layout
oras pull docker.io/bitnami/nginx:1.27 -o ./oci/nginx
tar -czf nginx-oci.tgz -C ./oci nginx
```

## 4.7 Transfer via offline media

1. Create compressed archives with checksums
2. Encrypt if media leaves secure facilities (`age` / GPG)
3. Maintain chain-of-custody log
4. Verify checksums **before** and **after** copy

```bash
cd /data/offline
tar -cvf airgap-bundle-$(date +%F).tar images/ charts/ binaries/ debs/
sha256sum airgap-bundle-*.tar | tee airgap-bundle.sha256
```

## 4.8 Import into Harbor

After Harbor is installed in the air-gap:

```bash
./platform/scripts/offline/import-images-harbor.sh \
  --registry registry.corp.local \
  --project platform \
  --dir /data/offline/images \
  --user robot\$platform+importer \
  --password-file /secure/robot.pass
```

Steps performed:

1. `docker load -i *.tar` (or `ctr images import`)
2. Retag to `registry.corp.local/<project>/<name>:<tag>`
3. `docker push`
4. Record digest mapping for GitOps values rewrites

## 4.9 Create offline / local Helm repository

```bash
# On internal HTTP server or Harbor OCI helm project
mkdir -p /var/www/helm
cp platform/helm/charts/*.tgz /var/www/helm/
helm repo index /var/www/helm --url https://helm.corp.local
# Serve via NGINX with TLS from internal CA
```

Cluster operators then use:

```bash
helm repo add corp https://helm.corp.local
helm repo update
helm search repo corp/
```

Argo CD should also point at this Helm repo (or use vendored charts in Git).

## 4.10 Rewrite image repositories

Replace upstream registries in values files:

| Upstream | Internal |
|----------|----------|
| `docker.io/library/nginx` | `registry.corp.local/library/nginx` |
| `quay.io/argoproj/argocd` | `registry.corp.local/argoproj/argocd` |
| `registry.k8s.io/ingress-nginx/...` | `registry.corp.local/ingress-nginx/...` |
| `ghcr.io/...` | `registry.corp.local/...` |

Use `platform/scripts/offline/rewrite-values-images.sh` to apply deterministic substitutions.

## 4.11 Configure imagePullSecrets

1. Create Harbor robot account (read-only for runtime pulls)
2. Create docker-registry secret in each namespace
3. Attach via ServiceAccount `imagePullSecrets` (preferred) or Pod spec

```bash
./platform/scripts/install/create-registry-secret.sh \
  --namespace apps-prod \
  --registry registry.corp.local \
  --sa default
```

## 4.12 Disable Internet dependency

| Component | Offline configuration |
|-----------|----------------------|
| containerd | No public mirrors; only Harbor |
| Helm | Only `corp` repo URL |
| GitLab | `gitlab_rails['omniauth_enabled']` only internal IdP; disable usage ping; no external container registry |
| GitLab Runner | `clone_url` internal; pull images only from Harbor helper/image |
| Argo CD | Only internal Git/Helm repos; `repoServer` no upstream |
| cert-manager | Internal CA Issuer (no Let's Encrypt) |
| Grafana | Provision dashboards from ConfigMaps; no grafana.com download |
| Trivy | Offline DB mirrored into cluster / PVC |

## 4.13 Configure GitLab / Runner / Argo CD offline

See Phases 6–8 for full values. Checklist:

- [ ] GitLab `external_url` uses internal hostname
- [ ] Dependency proxy / usage ping disabled
- [ ] Runner `image` and `helper_image` from Harbor
- [ ] Argo CD `repoServer` env has no proxy to Internet
- [ ] All Application sources use `gitlab.corp.local` / `helm.corp.local`

## 4.14 Verify no Internet dependency

```bash
# From a worker node (should fail/timeout)
curl -I --max-time 5 https://registry-1.docker.io/ || echo "expected failure"

# From cluster
./platform/scripts/validation/verify-install.sh --airgap-check
```

Proceed to [Phase 5 — Harbor](05-harbor.md).
