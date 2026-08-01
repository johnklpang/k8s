# Phase 17 — Backup & Disaster Recovery

## Backup domains

| Domain | Tool | Target |
|--------|------|--------|
| Cluster resources + PVCs | Velero | MinIO bucket `velero` |
| etcd | `etcdctl snapshot` | Secure offline + MinIO |
| GitLab | `backup-utility` / rake | MinIO `gitlab-backups` |
| Harbor | DB dump + blob store | MinIO / PVC snapshots |
| Argo CD | Redis/repo config + Git (source of truth) | Git + Velero |
| Helm values | Git | GitLab |

## Scripts

```bash
./platform/scripts/backup/backup.sh --component all
./platform/scripts/backup/restore.sh --component velero --id <name>
```

## Recovery validation

Quarterly DR test:

1. Restore etcd or rebuild cluster from Velero
2. Restore Harbor blobs + DB
3. Restore GitLab
4. Confirm Argo CD syncs apps to healthy
5. Record actual RTO/RPO

Proceed to [Phase 18 — Validation](18-validation.md).
