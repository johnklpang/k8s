# Cosign Image Signing (Air-Gap)

## Why

Image signing ensures runners and clusters only deploy artifacts built by trusted CI.

## Flow

1. Mirror `cosign` binary offline.
2. Generate key pair on HSM/secure admin host (or keyless if internal Fulcio exists — rare in air-gap).
3. CI signs images after push: `cosign sign --key cosign.key registry.corp.local/apps-prod/app:@digest`
4. Kyverno / admission policy verifies signature before admission.

Store public key in cluster ConfigMap; private key only in CI protected variables / HSM.
