# Runbook: Registry (Harbor) Failure

1. Check core/registry/redis/db pods
2. Validate MinIO/PVC backend
3. Confirm TLS secret
4. Fail-forward using DR Harbor replication if configured
5. Re-import critical platform images from offline media if corrupted
