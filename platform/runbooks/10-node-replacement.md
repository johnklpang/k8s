# Runbook: Node Replacement

1. Cordon + drain node
2. Remove from LB backends if applicable
3. Decommission host / rebuild via Ansible prepare + kubeadm join
4. Uncordon after Ready
5. Confirm Cilium health and pod reschedule
