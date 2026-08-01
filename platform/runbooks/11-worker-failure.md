# Runbook: Worker Failure

1. Identify node NotReady
2. Check kubelet/containerd/chrony
3. Drain if recoverable disk/net issues need reboot
4. If dead: delete node object after replacement join
5. Ensure PDBs allowed eviction / capacity remains
