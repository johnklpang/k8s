# Phase 2 — Prerequisites

Before installing Kubernetes or platform components, validate hardware, network, OS, PKI, DNS, and time synchronization. Skipping this phase is the most common root cause of flaky air-gap installs.

## 2.1 Hardware sizing

Sizing below targets a **production-capable lab / mid-size enterprise platform** hosting GitLab, Harbor, Argo CD, monitoring, and multiple application namespaces. Scale vertically for larger developer populations.

### Control plane nodes (×3)

| Resource | Minimum | Recommended |
|----------|---------|-------------|
| CPU | 4 vCPU | 8 vCPU |
| RAM | 16 GiB | 32 GiB |
| System disk | 100 GiB SSD | 200 GiB NVMe |
| etcd disk | dedicated 50+ GiB SSD | 100 GiB NVMe (low latency) |

**Why dedicated etcd disk:** etcd is latency-sensitive. Co-locating heavy Harbor/GitLab I/O on the same spindle causes API server instability.

### Worker nodes (×6)

| Resource | Minimum | Recommended |
|----------|---------|-------------|
| CPU | 8 vCPU | 16 vCPU |
| RAM | 32 GiB | 64 GiB |
| System disk | 100 GiB SSD | 200 GiB SSD |
| Container / image disk | 200 GiB | 500 GiB+ |
| Data disk (optional) | — | CSI-attached per workload |

### Suggested worker pools (labels)

| Label | Purpose | Suggested nodes |
|-------|---------|-----------------|
| `node-role.platform/gitlab=true` | GitLab, PostgreSQL, Gitaly, Redis | 2 |
| `node-role.platform/registry=true` | Harbor + MinIO | 2 |
| `node-role.platform/observability=true` | Prometheus, Loki, OpenSearch | 1–2 |
| `node-role.platform/general=true` | Runners + apps | remaining |

### Edge / shared hosts

| Host | CPU | RAM | Disk | Notes |
|------|-----|-----|------|-------|
| HAProxy ×2 | 2 | 4 GiB | 40 GiB | keepalived VIP |
| DNS/NTP/PKI | 2 | 4 GiB | 40 GiB | can be combined carefully |
| Offline bastion (connected side) | 4 | 16 GiB | 1 TiB+ | artifact download/staging |

### Storage capacity planning

| Consumer | Initial | Growth driver |
|----------|---------|---------------|
| Harbor / MinIO images | 1 TiB | image retention, layers |
| GitLab artifacts / LFS | 500 GiB | CI artifacts TTL |
| Prometheus TSDB | 200–500 GiB | scrape cardinality + retention |
| Loki / OpenSearch | 500 GiB–2 TiB | log volume |
| Velero backups | 1 TiB+ | daily cluster + PVC backups |

---

## 2.2 Network requirements

### Firewall ports (minimum)

| From | To | Port | Protocol | Purpose |
|------|----|------|----------|---------|
| Admins / jump | HAProxy VIP | 6443 | TCP | Kubernetes API |
| Admins | Ingress LB IP | 80, 443 | TCP | GitLab / Argo / Harbor / apps |
| All nodes | All nodes | 4240 | TCP | Cilium health |
| All nodes | All nodes | VXLAN/Geneve | UDP | Cilium overlay (if overlay mode) |
| Workers | Control plane VIP | 6443 | TCP | kubelet |
| Control plane | Control plane | 2379–2380 | TCP | etcd |
| Nodes | DNS | 53 | UDP/TCP | cluster + local DNS |
| Nodes | NTP | 123 | UDP | time sync |
| Runners | Harbor | 443 | TCP | image push/pull |
| Argo CD | GitLab | 443 | TCP | repo access |
| Ingress controller | Nodeports / pods | cluster | TCP | service backends |
| Velero | MinIO | 443 / 9000 | TCP | backup objects |

**Air-gap rule:** deny all outbound Internet (0.0.0.0/0) from cluster and platform VLANs. Allow only internal CIDRs.

### Load balancer

- **HAProxy** front-ends Kubernetes API (`6443`) and optionally Ingress (`80/443`).
- **MetalLB** allocates LoadBalancer IPs inside the cluster for Ingress (and optionally Harbor `LoadBalancer` mode).

---

## 2.3 DNS

Create internal A/AAAA records (example domain `corp.local`):

| Record | Target | Used by |
|--------|--------|---------|
| `api.k8s.corp.local` | API VIP | kubectl / kubelets |
| `*.apps.corp.local` | Ingress LB IP | applications |
| `gitlab.corp.local` | Ingress LB IP | SCM / CI |
| `registry.corp.local` | Ingress LB IP or Harbor LB | OCI pulls |
| `argocd.corp.local` | Ingress LB IP | GitOps UI/API |
| `grafana.corp.local` | Ingress LB IP | dashboards |
| `minio.corp.local` | Ingress LB IP | object storage |
| `ntp.corp.local` | NTP server | chrony |
| `pki.corp.local` | Internal CA / ACME | cert distribution |

**Why split DNS names:** certificate SANs stay clear; NetworkPolicies and Ingress rules are easier to audit.

---

## 2.4 Certificates (Internal PKI)

1. Operate an **internal CA** (e.g., `corp-root-ca`).
2. Distribute root/intermediate CA bundle to all nodes (`/etc/ssl/certs` or update-ca-certificates).
3. Issue certificates for Ingress hosts or use cert-manager with internal CA Issuer.
4. Harbor and GitLab registry TLS must be trusted by containerd on every node.

```bash
# Example: trust internal CA on Ubuntu 24.04
sudo cp corp-root-ca.crt /usr/local/share/ca-certificates/corp-root-ca.crt
sudo update-ca-certificates
sudo systemctl restart containerd
```

**Security implication:** untrusted registry CA → `ImagePullBackOff` with x509 errors. Fix CA trust, not by disabling TLS verification in production.

---

## 2.5 Time synchronization

Kubernetes certificates and JWT/OIDC tokens fail when clocks drift.

```bash
sudo apt-get install -y chrony
# point to internal NTP only
echo "server ntp.corp.local iburst" | sudo tee /etc/chrony/sources.d/corp.sources
sudo systemctl enable --now chrony
chronyc tracking
```

Acceptable drift: **< 100ms** preferred; alert if > 500ms.

---

## 2.6 Kernel parameters and OS tuning

Apply on all Kubernetes nodes (idempotent sysctl file):

```bash
cat <<'EOF' | sudo tee /etc/sysctl.d/99-kubernetes-airgap.conf
# Networking / Kubernetes
net.ipv4.ip_forward = 1
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.conf.all.forwarding = 1
net.ipv6.conf.all.forwarding = 1

# Connection tracking (busy Ingress / GitLab)
net.netfilter.nf_conntrack_max = 1048576
net.nf_conntrack_max = 1048576

# File descriptors / inotify (IDE-like CI, many watches)
fs.file-max = 2097152
fs.inotify.max_user_instances = 8192
fs.inotify.max_user_watches = 1048576

# Avoid swap thrash (swap disabled separately)
vm.swappiness = 0
EOF
sudo sysctl --system
```

Load modules:

```bash
cat <<'EOF' | sudo tee /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
sudo modprobe overlay
sudo modprobe br_netfilter
```

---

## 2.7 Swap

Kubernetes requires swap disabled (unless intentionally using swap feature gates — not recommended for this guide).

```bash
sudo swapoff -a
sudo sed -i '/ swap / s/^/#/' /etc/fstab
```

---

## 2.8 SELinux / AppArmor

- **Ubuntu 24.04** defaults to **AppArmor**, not SELinux.
- Keep AppArmor enabled; use distribution Kubernetes packages / kubelet defaults that ship compatible profiles.
- If custom profiles block container runtimes, audit `dmesg` / `journalctl` rather than globally disabling AppArmor.

```bash
sudo aa-status | head
# Do NOT set AppArmor to complain mode cluster-wide in production
```

---

## 2.9 containerd configuration notes (air-gap)

Configure containerd to:

1. Trust the internal CA
2. Prefer Harbor as the default registry mirror for platform namespaces
3. Use `config_path` for hosts (containerd 1.x/2.x style)

Example host mirror for Harbor (see `platform/configs/` and install scripts for full files):

```toml
# /etc/containerd/certs.d/registry.corp.local/hosts.toml
server = "https://registry.corp.local"

[host."https://registry.corp.local"]
  capabilities = ["pull", "resolve", "push"]
  ca = "/etc/ssl/certs/corp-root-ca.pem"
```

---

## 2.10 Software versions (pin for air-gap)

Pin versions in `platform/images/image-list.txt` and Helm chart versions in `platform/helm/charts/chart-list.txt`. Example baseline:

| Component | Version family |
|-----------|----------------|
| Kubernetes | v1.32.x |
| Cilium | 1.16.x / 1.17.x (match K8s) |
| Harbor | 2.12.x |
| GitLab Chart | 8.x (maps to GitLab 17.x — verify matrix) |
| Argo CD | 2.14.x / 3.x (pin tested) |
| cert-manager | 1.16.x+ |
| Ingress NGINX | 4.11.x+ |
| MetalLB | 0.14.x+ |
| kube-prometheus-stack | 65.x+ |

**Why pin:** air-gap upgrades are deliberate promotions of mirrored artifacts, not floating `latest`.

---

## 2.11 Access prerequisites

- SSH key auth to all nodes from jump host
- `sudo` privileges for bootstrap
- Offline packages for: `containerd`, `kubeadm`, `kubelet`, `kubectl`, Helm, chrony, HAProxy, keepalived
- Internal package mirror (Aptly / Nexus / simple `nginx` file server) strongly recommended

---

## 2.12 Validation checklist (pre-flight)

- [ ] All nodes resolve `api.k8s.corp.local` and registry/GitLab hostnames
- [ ] Chrony synced to internal NTP
- [ ] Internal CA trusted by OS and containerd
- [ ] Swap off; required sysctl applied
- [ ] Firewall allows cluster ports; Internet egress denied
- [ ] Disk latency for etcd acceptable (`fio` recommended)
- [ ] Artifact bundles present (images, charts, debs) on offline media

Proceed to [Phase 3 — Folder Structure](03-folder-structure.md).
