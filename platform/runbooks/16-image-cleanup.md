# Runbook: Image Cleanup

1. Apply Harbor retention policies
2. Run Harbor GC in maintenance window
3. Optionally prune unused node images (`crictl rmi` unused) carefully
