# Runbook: Initial Installation

## Purpose
Bring up the air-gap GitOps platform on a prepared Kubernetes cluster.

## Prerequisites
- Phase 2 checklist complete
- Offline images imported to Harbor (or first-boot node preloads)
- Helm charts available via internal repo or offline tarballs

## Steps
1. Install Cilium, MetalLB, Ingress, cert-manager (`cluster-install.sh` or Ansible).
2. Install MinIO → Harbor → GitLab → Argo CD → Runner → Monitoring → Velero.
3. Apply ClusterIssuer and Certificates.
4. Create Harbor projects/robots and registry pull secrets.
5. Register Argo CD repos and sync sample apps.
6. Run `verify-install.sh --airgap-check`.

## Validation
- All platform pods Running
- GitLab UI login works
- Harbor health API OK
- Argo CD shows Healthy apps
