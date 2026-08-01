# Phase 1 — Architecture

This phase defines the logical and physical architecture of the air-gapped GitOps CI/CD platform, including network topology, GitOps control loops, component relationships, and traffic flows.

## Why this architecture

An air-gapped enterprise cluster cannot pull charts or images from the public Internet. All artifacts must be mirrored once into internal registries and repositories, then consumed exclusively from those internal sources. The design below separates:

1. **Control plane** (Kubernetes API, etcd, controllers)
2. **Platform plane** (GitLab, Argo CD, Harbor, MinIO, observability)
3. **Workload plane** (business applications)
4. **Edge plane** (HAProxy, MetalLB, Ingress, DNS, PKI, NTP)

Trade-off: more components increase operational burden, but provide enterprise capabilities (immutable GitOps history, signed images, centralized secrets, and recoverable backups) required for regulated environments.

---

## 1.1 Logical Architecture

```mermaid
flowchart TB
  subgraph Edge["Edge / Shared Services"]
    DNS[Local DNS]
    NTP[Local NTP]
    PKI[Internal PKI / CA]
    HAP[HAProxy VIP]
  end

  subgraph K8s["Kubernetes Cluster"]
    CP[Control Plane x3]
    WK[Workers x6]
    CIL[Cilium CNI]
    MLB[MetalLB]
    ING[NGINX Ingress]
  end

  subgraph Platform["Platform Namespaces"]
    GL[GitLab CE]
    GR[GitLab Runner]
    AC[Argo CD]
    HB[Harbor]
    MO[MinIO]
    CM[cert-manager]
    SS[Sealed Secrets]
    MON[Prometheus / Grafana / Loki]
    FB[Fluent Bit]
    OS[OpenSearch]
    VL[Velero]
  end

  subgraph Apps["Application Namespaces"]
    A1[Spring Boot]
    A2[React]
    A3[NGINX]
    A4[Node.js]
    A5[Flask]
  end

  Dev[Developers / Operators] --> HAP
  HAP --> ING
  ING --> GL
  ING --> AC
  ING --> HB
  ING --> Apps
  GL --> GR
  GR --> HB
  GL --> AC
  AC --> Apps
  HB --> Apps
  MO --> GL
  MO --> HB
  MO --> VL
  CM --> ING
  SS --> Apps
  MON --> Platform
  MON --> Apps
  DNS --> Edge
  NTP --> Edge
  PKI --> CM
  CP --- WK
  CIL --- WK
  MLB --- ING
```

### Logical tiers

| Tier | Responsibility | Examples |
|------|----------------|----------|
| Edge | Ingress VIP, name resolution, time, trust anchors | HAProxy, DNS, NTP, Internal CA |
| Cluster | Scheduling, networking, storage attachment | kube-apiserver, etcd, Cilium, MetalLB |
| Platform | SCM, CI, GitOps, registry, observability, backup | GitLab, Argo CD, Harbor, Prometheus |
| Workloads | Business services | Sample and production apps |

---

## 1.2 Physical Architecture

```mermaid
flowchart LR
  subgraph RackA["Rack A"]
    CP1[cp-01]
    W1[worker-01]
    W2[worker-02]
  end

  subgraph RackB["Rack B"]
    CP2[cp-02]
    W3[worker-03]
    W4[worker-04]
  end

  subgraph RackC["Rack C"]
    CP3[cp-03]
    W5[worker-05]
    W6[worker-06]
  end

  subgraph EdgeHosts["Edge Hosts"]
    LB1[haproxy-01]
    LB2[haproxy-02]
    ST[storage / NFS or SAN]
  end

  VIP[API / Ingress VIP] --> LB1
  VIP --> LB2
  LB1 --> CP1
  LB1 --> CP2
  LB1 --> CP3
  LB2 --> CP1
  LB2 --> CP2
  LB2 --> CP3
  CP1 --- CP2
  CP2 --- CP3
  W1 & W2 & W3 & W4 & W5 & W6 --> ST
```

### Node roles

| Role | Count | Notes |
|------|------:|-------|
| Control plane | 3 | Odd count for etcd quorum; no general workloads |
| Workers | 6 | Platform and application pods; label for dedicated pools if needed |
| HAProxy | 2 | Active/passive or keepalived VIP for API + optional Ingress frontend |
| Storage | Shared | CSI-backed block/file for PVCs; object storage via MinIO |

**Why 3+6:** Three control planes survive one full failure with quorum. Six workers allow spreading stateful platform pods (GitLab, Harbor, Prometheus) with anti-affinity while leaving capacity for application HPA bursts.

---

## 1.3 Network Diagram

```mermaid
flowchart TB
  subgraph Mgmt["Management VLAN 10.10.0.0/24"]
    OPS[Ops Jump Host]
    DNS2[DNS / NTP / PKI]
  end

  subgraph ClusterNet["Cluster VLAN 10.20.0.0/24"]
    VIP2[10.20.0.10 VIP]
    CPS[Control Planes 10.20.0.11-13]
    WKS[Workers 10.20.0.21-26]
  end

  subgraph LBNet["LoadBalancer Pool 10.30.0.0/24"]
    MLB2[MetalLB Pool 10.30.0.10-50]
  end

  subgraph PodNet["Pod CIDR 10.244.0.0/16"]
    PODS[Cilium Pods]
  end

  subgraph SvcNet["Service CIDR 10.96.0.0/12"]
    SVCS[ClusterIP Services]
  end

  OPS --> VIP2
  VIP2 --> CPS
  CPS --> WKS
  WKS --> PODS
  PODS --> SVCS
  MLB2 --> WKS
  DNS2 --> ClusterNet
```

### Address plan (example — adjust to site standards)

| Network | CIDR | Purpose |
|---------|------|---------|
| Management | 10.10.0.0/24 | Jump hosts, DNS, NTP, PKI, HAProxy management |
| Cluster nodes | 10.20.0.0/24 | Control plane + worker node IPs |
| MetalLB pool | 10.30.0.0/24 | External LoadBalancer IPs for Ingress/Harbor/GitLab |
| Pod CIDR | 10.244.0.0/16 | Cilium pod network |
| Service CIDR | 10.96.0.0/12 | Kubernetes ClusterIP services |

**Security implication:** Management VLAN should be firewalled from pod networks except for approved observability and bastion paths. Never expose etcd or kubelet ports beyond the cluster VLAN.

---

## 1.4 GitOps Diagram

```mermaid
sequenceDiagram
  autonumber
  participant Dev as Developer
  participant GL as GitLab
  participant CI as GitLab Runner
  participant HB as Harbor
  participant Git as GitOps Repo
  participant AC as Argo CD
  participant K8s as Kubernetes

  Dev->>GL: git push application code
  GL->>CI: trigger pipeline
  CI->>CI: lint / test / scan
  CI->>CI: docker build
  CI->>HB: push image (internal registry)
  CI->>Git: commit chart values (image tag)
  AC->>Git: poll / webhook detect change
  AC->>K8s: sync Helm/Kustomize manifests
  K8s->>HB: pull image via imagePullSecrets
  AC-->>Dev: sync status healthy
```

### Why GitOps (Argo CD) instead of `kubectl apply` from CI

| Approach | Pros | Cons |
|----------|------|------|
| CI pushes to cluster | Simple initially | Credential sprawl; weak drift detection |
| GitOps pull (Argo CD) | Desired state in Git; self-heal; audit trail | Requires Git discipline and RBAC design |

In air-gap environments, GitOps also reduces the need for CI runners to hold broad cluster-admin credentials.

---

## 1.5 Component Relationship

```mermaid
flowchart LR
  GL[GitLab] -->|stores code & CI| Repo[(Git Repos)]
  Repo --> Runner[GitLab Runner]
  Runner -->|pushes OCI| Harbor
  Runner -->|updates values| Repo
  Repo --> Argo[Argo CD]
  Argo -->|deploys| Workloads
  Harbor -->|images| Workloads
  MinIO[(MinIO)] -->|artifacts/backups| GL
  MinIO -->|registry backend| Harbor
  MinIO -->|Velero| Velero
  CM[cert-manager] -->|TLS| Ingress
  Sealed[Sealed Secrets] -->|decrypt| Workloads
  Prom[Prometheus] -->|scrape| GL & Argo & Harbor & Nodes
```

---

## 1.6 Data Flow

| Data type | Source | Path | Destination | Retention note |
|-----------|--------|------|-------------|----------------|
| Source code | Developer laptop | HTTPS → GitLab | Gitaly volumes / object storage | Backup via GitLab + Velero |
| Container images | Runner build | OCI push | Harbor + MinIO backend | Retention/GC policies |
| Helm values | CI commit | Git | Argo CD | Immutable history in Git |
| Secrets | SealedSecrets / ESO | Encrypted in Git / external store | Pods as Secrets | Never store plaintext in Git |
| Metrics | kube-state / exporters | scrape | Prometheus | Size retention for disk |
| Logs | Pods | Fluent Bit | Loki / OpenSearch | Index lifecycle policies |
| Backups | Velero / GitLab rake | object storage | MinIO buckets | Test restores quarterly |

---

## 1.7 Traffic Flow

### North-south (user → service)

```mermaid
flowchart LR
  User --> VIP[HAProxy / MetalLB IP]
  VIP --> ING[NGINX Ingress]
  ING -->|TLS terminate or passthrough| Svc[Service]
  Svc --> Pod[Application Pod]
```

### East-west (pod → pod)

Cilium enforces NetworkPolicies. Platform namespaces allow only required ports (e.g., Runner → Harbor 443, Argo CD → GitLab 443, apps → their databases).

### Control traffic

| Flow | Port | Notes |
|------|------|-------|
| kubectl / API clients → VIP | 6443 | HAProxy → control plane |
| Nodes → API | 6443 | kubelet, controllers |
| etcd peer | 2380 | control plane only |
| Cilium / Hubble (optional) | cluster-internal | observability |
| Ingress HTTP/HTTPS | 80/443 | MetalLB → Ingress controller |

---

## 1.8 Namespace model

| Namespace | Purpose |
|-----------|---------|
| `ingress-nginx` | Ingress controller |
| `metallb-system` | Load balancer |
| `cert-manager` | Certificate automation |
| `harbor` | Container registry |
| `gitlab` | GitLab CE |
| `gitlab-runner` | Runners |
| `argocd` | GitOps controller |
| `minio` | Object storage |
| `monitoring` | Prometheus stack |
| `logging` | Loki / Fluent Bit / OpenSearch |
| `velero` | Backup |
| `sealed-secrets` | Secret encryption controller |
| `apps-*` | Application environments (`apps-dev`, `apps-staging`, `apps-prod`) |

**Why separate namespaces:** blast-radius reduction, clearer NetworkPolicies, and distinct RBAC boundaries between platform operators and application teams.

---

## 1.9 Design decisions and trade-offs

1. **Harbor over plain Docker Registry** — Harbor adds RBAC, retention, vulnerability scanning, and replication. Cost: more CPU/RAM and operational complexity.
2. **GitLab CE in-cluster** — keeps SCM/CI inside the air-gap. Trade-off: large stateful footprint; for extreme scale, external PostgreSQL/Gitaly is preferred.
3. **Kubernetes executor for runners** — better isolation than Docker socket mounting. Trade-off: slightly slower cold starts; mitigated with warm pods / cache PVC.
4. **Sealed Secrets + optional External Secrets** — Sealed Secrets works fully offline; ESO is useful when an internal vault exists.
5. **Cilium** — eBPF networking and NetworkPolicy performance; requires compatible kernel on Ubuntu 24.04 (met by default LTS kernels).

Proceed to [Phase 2 — Prerequisites](02-prerequisites.md).
