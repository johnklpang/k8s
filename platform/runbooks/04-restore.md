# Runbook: Restore

## Order of restore (disaster)
1. etcd / cluster control plane
2. CNI / storage / Ingress
3. MinIO
4. Harbor
5. GitLab
6. Argo CD (then sync apps)
7. Monitoring

## Commands
```bash
./platform/scripts/backup/restore.sh --component velero --id <backup>
./platform/scripts/backup/restore.sh --component gitlab --id <timestamp>
```

Validate with `verify-install.sh`.
