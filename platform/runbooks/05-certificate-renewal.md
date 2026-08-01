# Runbook: Certificate Renewal

cert-manager renews automatically when using ClusterIssuer.
Manual check:
```bash
kubectl get certificates -A
kubectl describe certificate <name> -n <ns>
```
Rotate corporate CA: distribute new CA → update-ca-certificates → restart containerd → update cert-manager CA secret.
