# Runbook: Upgrade / Patch

## Principles
- Promote mirrored artifacts only (no live Internet pulls)
- Backup first (`backup.sh --component all`)
- Upgrade one component family at a time
- Validate after each step

## Steps
1. Import new chart/image versions into Harbor/Helm repo.
2. Update values pins.
3. `upgrade.sh --component <name> --chart <tgz>`
4. `health-check.sh`
5. Document version in change ticket.
