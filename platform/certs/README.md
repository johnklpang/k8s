# Certificates

**Never commit private keys** (`.key`, `.pem` with private material) to Git.

## Contents

| File | Purpose |
|------|---------|
| `cluster-issuer.yaml` | cert-manager ClusterIssuer using internal CA |
| `corp-ca.crt.example` | Placeholder — replace with real CA bundle in air-gap |

## Bootstrap internal CA into cert-manager

```bash
kubectl -n cert-manager create secret tls corp-ca-keypair \
  --cert=corp-ca.crt --key=corp-ca.key

kubectl apply -f cluster-issuer.yaml
```

Distribute `corp-ca.crt` to all nodes and to Argo CD / GitLab Runner trust stores.
