<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# vault

## Purpose
HashiCorp Vault server (single replica) running on the on-premise cluster, used for secrets management — specifically AppRole-based secret injection into the cloud-cluster backend (`VAULT_ROLE_ID`/`VAULT_SECRET_ID`).

## Key Files

| File | Description |
| --- | --- |
| `deployment.yaml` | `Deployment` `vault` (namespace `ns-vault`), image `hashicorp/vault:1.14.5`, file-backed storage at `/vault/data` via `vault-data` PVC, `IPC_LOCK` capability added, **TLS disabled** on the listener (`tls_disable: true`) |
| `service.yaml` | `Service` `vault` (NodePort): port 8200 → nodePort `30301`, plus telemetry port 9102 |
| `external-service.yaml` | `Service` `vault` (type `ExternalName`) resolving to `vault.guardians.onprem`, pointing at port 8200/targetPort 30301 — used so in-cluster consumers can reach Vault via a stable DNS name across the NodePort |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- **`external-service.yaml` and `service.yaml` both define a `Service` named `vault` in `ns-vault`** with different `spec.type` (ExternalName vs NodePort) — only one can be applied at a time under that name; check which one is actually live in-cluster before assuming both are active simultaneously. This looks like an either/or deployment choice, not a validated dual-apply.
- `VAULT_LOCAL_CONFIG` in `deployment.yaml` sets `tls_disable: true` — Vault traffic on this cluster is plaintext HTTP. This is a real security gap in the current infra, not a documentation nit; flag it rather than propagating the assumption to new configs.
- `runAsUser: 0` (root) in the pod's `securityContext` is required for the `IPC_LOCK` capability Vault uses to prevent memory swapping — don't remove it without an alternative (e.g. `disable_mlock` in Vault config, with the security tradeoff that implies).

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>`.
- After deploying, Vault starts **sealed** — it must be initialized/unsealed out-of-band (`vault operator init`/`unseal`) before AppRole auth (used by `../../cloud-cluster/backend`) will function. This directory does not automate that step.

### Common Patterns
- `vault-data` PVC referenced by the Deployment is not defined in this directory — confirm it exists in `ns-vault` before deploying fresh.

## Dependencies

### Internal
- Consumed by `../../cloud-cluster/backend` via AppRole (`VAULT_URI=http://vault.guardians.onprem:30301`).
- Scraped by `../monitoring/workload/vault-exporter.yaml` (separate exporter Deployment, not in this directory).

### External
- `hashicorp/vault:1.14.5` image.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
