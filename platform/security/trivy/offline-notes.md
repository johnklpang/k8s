# Trivy Offline Scanning

In air-gap environments Trivy cannot download vulnerability DBs from the Internet.

## Procedure

1. On a connected host, run `trivy image --download-db-only` (and Java DB if needed).
2. Archive `~/.cache/trivy` and transfer offline.
3. Mount the DB into CI job pods / Harbor Trivy adapter PVC.
4. Use flags: `--skip-db-update --offline-scan`.

Harbor values set `trivy.skipUpdate: true` and `offlineScan: true`.
