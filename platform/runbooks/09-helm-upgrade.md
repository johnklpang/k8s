# Runbook: Helm Upgrade (generic)

```bash
helm -n <ns> history <release>
./platform/scripts/ops/upgrade.sh --component <c> --chart <chart>
./platform/scripts/ops/rollback.sh -n <ns> --release <release>   # if needed
```
