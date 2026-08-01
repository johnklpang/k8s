# Runbook: Backup

## Daily
- Velero schedule (02:00 UTC)
- GitLab backup to MinIO
- Harbor DB + blob consistency check

## Commands
```bash
./platform/scripts/backup/backup.sh --component all
```

## Evidence
Store checksums and backup IDs in the change/ops log.
