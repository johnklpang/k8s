# Runbook: Control Plane Failure

- 1 of 3 down: cluster continues (etcd quorum 2/3)
- Investigate API/etcd/disk latency
- Restore member via kubeadm join --control-plane if replaced
- Never delete etcd volumes without snapshot
