# Terraform (optional)

Use Terraform to provision VMs, DNS records, and HAProxy/keepalived where your VMware/OpenStack/Proxmox APIs are reachable **inside** the air-gap.

This repository focuses on Kubernetes/GitOps artifacts. Keep provider credentials in a private backend; do not commit `*.tfstate` or secrets.
