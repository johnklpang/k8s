# Ingress notes

Platform Ingress controller values: `platform/helm/values/ingress-nginx-prod.yaml`.

Application Ingress resources are defined in each sample chart under `platform/apps/*/helm/templates/ingress.yaml`.

Ensure DNS `*.apps.corp.local` points to the MetalLB IP assigned to `ingress-nginx-controller`.
