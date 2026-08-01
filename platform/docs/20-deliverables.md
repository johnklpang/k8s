# Phase 20 — Deliverables Index

Complete inventory of production artifacts in this repository.

## Documentation

- `README.md` — TOC and overview
- `platform/docs/01-architecture.md` … `20-deliverables.md`

## Offline / Images

- `platform/images/image-list.txt`
- `platform/helm/charts/chart-list.txt`
- `platform/scripts/offline/*.sh`

## Install / Ops Scripts

- `platform/scripts/lib/common.sh`
- `platform/scripts/install/*.sh`
- `platform/scripts/backup/*.sh`
- `platform/scripts/ops/*.sh`
- `platform/scripts/validation/*.sh`

## Helm Values

- `platform/helm/values/harbor-prod.yaml`
- `platform/helm/values/gitlab-prod.yaml`
- `platform/helm/values/gitlab-runner-prod.yaml`
- `platform/helm/values/argocd-prod.yaml`
- `platform/helm/values/ingress-nginx-prod.yaml`
- `platform/helm/values/cert-manager-prod.yaml`
- `platform/helm/values/metallb-prod.yaml`
- `platform/helm/values/minio-prod.yaml`
- `platform/helm/values/velero-prod.yaml`
- `platform/monitoring/values/*.yaml`

## Argo CD

- `platform/argocd/projects/*.yaml`
- `platform/argocd/applications/*.yaml`
- `platform/argocd/applicationsets/*.yaml`

## Configs

- `platform/configs/haproxy/haproxy.cfg`
- `platform/configs/metallb/*.yaml`
- `platform/configs/cilium/values.yaml`
- `platform/configs/ingress/*.yaml`
- `platform/configs/coredns/coredns-custom.yaml`

## Apps

- `platform/apps/{spring-boot,react,nginx,nodejs,flask}/` — Dockerfile, source, Helm charts

## CI

- `platform/gitlab/ci/.gitlab-ci.yml`
- `platform/gitlab/ci/templates/*.yml`

## Ansible

- `platform/ansible/inventory/hosts.yml`
- `platform/ansible/group_vars/all.yml`
- `platform/ansible/playbooks/*.yml`

## Security / Backup / Runbooks

- `platform/security/**`
- `platform/backup/**`
- `platform/runbooks/**`
- `platform/monitoring/dashboards/**`
- `platform/monitoring/alerts/**`

## Certificates helpers

- `platform/certs/README.md` — how to issue/import; no private keys committed
