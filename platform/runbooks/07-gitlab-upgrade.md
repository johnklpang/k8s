# Runbook: GitLab Upgrade

1. Mirror new chart + images
2. Backup GitLab
3. Read version upgrade path (no skipping unsupported jumps)
4. `upgrade.sh --component gitlab --chart <new.tgz>`
5. Watch migrations via toolbox/webservice logs
6. Verify CI and clone paths
