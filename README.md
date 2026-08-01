# Air-Gapped Kubernetes GitOps CI/CD Platform

**Enterprise production deployment guide** for implementing a complete GitOps CI/CD platform in a fully air-gapped Kubernetes environment.

This repository contains documentation, Helm values, automation scripts, Ansible playbooks, sample applications, operational runbooks, and validation tooling suitable for system administrators and DevOps engineers.

> **Audience:** Linux system administrators transitioning into Kubernetes and GitOps, platform engineers, and DevSecOps teams operating isolated (no-Internet) environments.

---

## Table of Contents

| Phase | Document | Description |
|------:|----------|-------------|
| 1 | [Architecture](platform/docs/01-architecture.md) | Logical/physical architecture, network, GitOps, data & traffic flows (Mermaid) |
| 2 | [Prerequisites](platform/docs/02-prerequisites.md) | Hardware sizing, network, DNS, PKI, NTP, kernel/OS tuning |
| 3 | [Folder Structure](platform/docs/03-folder-structure.md) | Enterprise repository layout and conventions |
| 4 | [Offline Repository Preparation](platform/docs/04-offline-preparation.md) | Image/chart download, export, transfer, Harbor import |
| 5 | [Harbor Deployment](platform/docs/05-harbor.md) | Registry with TLS, robots, retention, GC, backup |
| 6 | [GitLab Deployment](platform/docs/06-gitlab.md) | GitLab CE Helm install, HA considerations, backup |
| 7 | [GitLab Runner](platform/docs/07-gitlab-runner.md) | Kubernetes executor, RBAC, cache, autoscaling |
| 8 | [ArgoCD](platform/docs/08-argocd.md) | Projects, Applications, ApplicationSets, sync policies |
| 9 | [Internal Helm Repository](platform/docs/09-helm-repository.md) | Packaging, indexing, promotion, rollback |
| 10 | [Application Deployment](platform/docs/10-applications.md) | Sample Spring Boot, React, NGINX, Node.js, Flask apps |
| 11 | [GitLab CI/CD](platform/docs/11-gitlab-ci.md) | Production pipeline stages through ArgoCD sync |
| 12 | [Automation Scripts](platform/docs/12-automation-scripts.md) | Idempotent Bash installers, backup, health checks |
| 13 | [Ansible Automation](platform/docs/13-ansible.md) | Playbooks for OS prep through platform verification |
| 14 | [Runbooks](platform/docs/14-runbooks.md) | Installation, upgrade, DR, incident response |
| 15 | [Monitoring](platform/docs/15-monitoring.md) | Prometheus, Grafana, Loki, Fluent Bit, OpenSearch |
| 16 | [Security Hardening](platform/docs/16-security.md) | PSS, Kyverno, NetworkPolicy, Cosign, Trivy, Falco |
| 17 | [Backup & Disaster Recovery](platform/docs/17-backup-dr.md) | Velero, etcd, GitLab, Harbor, ArgoCD restore |
| 18 | [Validation](platform/docs/18-validation.md) | Post-install verification scripts |
| 19 | [Troubleshooting](platform/docs/19-troubleshooting.md) | Common failures and remediation |
| 20 | [Deliverables Index](platform/docs/20-deliverables.md) | Complete file inventory |

---

## Target Infrastructure

| Layer | Specification |
|-------|---------------|
| OS | Ubuntu Server 24.04 LTS |
| Kubernetes | v1.32+ |
| CNI | Cilium |
| Runtime | containerd |
| Control Plane | 3 nodes (HA) |
| Workers | 6 nodes |
| L4 LB | HAProxy |
| L2/L3 LB | MetalLB |
| Ingress | NGINX Ingress Controller |
| DNS | Local authoritative DNS |
| PKI | Internal CA |
| Time | Local NTP |
| Network | Fully air-gapped (no Internet after artifact import) |

## Platform Components

| Category | Components |
|----------|------------|
| SCM / CI | GitLab CE, GitLab Runner |
| GitOps | Argo CD |
| Registry / Storage | Harbor, MinIO |
| Certificates / Secrets | cert-manager, Sealed Secrets, External Secrets (optional) |
| Observability | Metrics Server, Prometheus, Grafana, Loki, Fluent Bit, OpenSearch |
| Backup | Velero |
| Optional UI | Kubernetes Dashboard |

## GitOps Flow

```text
Developer
  → GitLab Repository
  → GitLab CI Pipeline
  → Build Docker Image
  → Push Image → Harbor Registry
  → Update Helm Values → Git Repository
  → Argo CD detects changes
  → Deploy to Kubernetes
```

## Quick Start (Air-Gap)

1. On a connected **jump/bastion** host, run offline download scripts under `platform/scripts/offline/`.
2. Transfer artifacts via approved offline media to the air-gapped network.
3. Import images into Harbor and host the internal Helm repository.
4. Bootstrap the Kubernetes cluster (HAProxy → kubeadm/Cilium → MetalLB → Ingress).
5. Install platform components with `platform/scripts/install/` or Ansible playbooks.
6. Validate with `platform/scripts/validation/verify-install.sh`.
7. Onboard applications via Argo CD Applications / ApplicationSets.

Detailed procedures begin in [Phase 1 — Architecture](platform/docs/01-architecture.md).

## Repository Layout

See [Phase 3 — Folder Structure](platform/docs/03-folder-structure.md) for the full enterprise layout under `platform/`.

## Design Principles

- **No Internet dependency** after initial artifact import
- **Idempotent** installers safe to re-run
- **Git as source of truth** for application and platform configuration
- **Least privilege** RBAC and Pod Security Standards
- **Defense in depth**: TLS everywhere, image signing/scanning, network policies
- **Operability first**: runbooks, health checks, backup/restore for every stateful component

## License

See [LICENSE](LICENSE).
