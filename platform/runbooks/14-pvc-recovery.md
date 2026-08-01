# Runbook: PVC Recovery

1. `kubectl get pvc,pv -A`
2. Check CSI driver / storage backend
3. Restore volume via Velero / storage snapshot
4. Reattach to workload; avoid deleting PV with `Retain` reclaim until copied
