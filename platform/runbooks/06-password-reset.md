# Runbook: Password Reset

## GitLab root
Use toolbox/`gitlab-rake` password reset procedures from GitLab docs mirrored internally.

## Harbor admin
`harborctl` or UI with break-glass admin; rotate robot accounts after incident.

## Grafana
Reset admin secret in values / Kubernetes secret and restart pods.
