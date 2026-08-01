# Phase 18 — Validation

Primary entrypoint:

```bash
./platform/scripts/validation/verify-install.sh
./platform/scripts/validation/health-check.sh
```

## Checks performed

- Namespaces exist
- Critical Deployments/StatefulSets Ready
- PVCs Bound
- Services have endpoints
- Ingress addresses assigned
- Certificates Ready / not expiring < 14 days
- DNS resolution for platform hosts
- GitLab `/help` and API health
- Harbor `/api/v2.0/health`
- Argo CD application list / API
- Runner online in GitLab API
- Prometheus targets up
- Air-gap egress denial (optional)

Proceed to [Phase 19 — Troubleshooting](19-troubleshooting.md).
