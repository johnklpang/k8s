# Phase 13 — Ansible Automation

Ansible prepares OS nodes and can invoke Helm installers for platform components. Inventory example: `platform/ansible/inventory/hosts.yml`.

## Playbooks

| Playbook | Purpose |
|----------|---------|
| `prepare-servers.yml` | packages, sysctl, swap, chrony, CA trust |
| `install-kubernetes.yml` | containerd, kubeadm join/init |
| `install-helm.yml` | Helm binary from offline bundle |
| `install-harbor.yml` | wrap Harbor Helm install |
| `install-gitlab.yml` | wrap GitLab Helm install |
| `install-argocd.yml` | wrap Argo CD Helm install |
| `install-monitoring.yml` | kube-prometheus-stack + logging |
| `install-gitlab-runner.yml` | runner chart |
| `configure-registry.yml` | containerd hosts.toml + pull secrets |
| `configure-tls.yml` | distribute CA / request certs |
| `configure-rbac.yml` | baseline ClusterRoles/bindings |
| `verify-installation.yml` | end-to-end checks |

## Usage

```bash
cd platform/ansible
ansible-playbook -i inventory/hosts.yml playbooks/prepare-servers.yml
ansible-playbook -i inventory/hosts.yml playbooks/install-kubernetes.yml
# ... platform components after CNI/MetalLB/Ingress
ansible-playbook -i inventory/hosts.yml playbooks/verify-installation.yml
```

Proceed to [Phase 14 — Runbooks](14-runbooks.md).
