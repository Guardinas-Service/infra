<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# workload

## Purpose
Standalone metrics-exporter `Deployment`/`Service` pairs (each bundled with its own `ServiceMonitor`) for services that don't expose Prometheus metrics natively: ArgoCD, Harbor, PostgreSQL, Redis, and Vault. Unlike `../servicemonitor/`, these files deploy an actual exporter workload, not just a scrape config for an existing Service.

## Key Files

| File | Description |
| --- | --- |
| `argocd-server-metrics.yaml` | Deployment/Service `argocd-metrics` (namespace `argocd`, image `quay.io/argoproj/argocd:v2.12.10` running `argocd-metrics`) + Service `argocd-application-controller-metrics` + two ServiceMonitors. **Commented out in `../kustomization.yaml` — not currently deployed** |
| `harbor-exporter.yaml` | Deployment/Service/ServiceMonitor `harbor-exporter` (namespace `ns-monitoring`), image `goharbor/harbor-exporter:v2.10.0`; embeds plaintext `HARBOR_PASSWORD`/`HARBOR_DATABASE_PASSWORD` env vars pointing at `harbor.example.com` |
| `postgres-exporter.yaml` | Deployment/Service `postgres-exporter` (namespace `ns-db`), image `quay.io/prometheuscommunity/postgres-exporter`; `DATA_SOURCE_NAME` embeds a plaintext Postgres connection string |
| `redis-exporter.yaml` | Deployment/Service `redis-exporter` (namespace `ns-db`), image `oliver006/redis_exporter:v1.61.0`; embeds a plaintext `REDIS_PASSWORD` env var |
| `vault-exporter.yaml` | Deployment/Service/ServiceMonitor `vault-exporter` (namespace `ns-vault`), image `giantswarm/vault-exporter:latest`, reads its Vault token from a `vault-exporter-token` Secret (not embedded — the one file here that does this correctly). **Commented out in `../kustomization.yaml` — not currently deployed** |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `harbor-exporter.yaml`, `postgres-exporter.yaml`, and `redis-exporter.yaml` all embed **plaintext credentials directly in the Deployment's env vars** (Harbor admin password, Postgres DSN with password, Redis password). `vault-exporter.yaml` shows the better pattern (`secretKeyRef` to `vault-exporter-token`) — follow that pattern for any new exporter rather than the plaintext ones.
- `argocd-server-metrics.yaml` and `vault-exporter.yaml` exist as files but are **commented out** in `../kustomization.yaml`, so editing them has no effect on the live cluster until they're uncommented — don't assume a change here is deployed without checking.
- `vault-exporter.yaml`'s image tag is `latest` (the only unpinned image tag in this tier) — be aware a redeploy could pull a different version than what's currently running.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>`.
- If uncommenting `argocd-server-metrics.yaml` or `vault-exporter.yaml` in `../kustomization.yaml`, run `kubectl kustomize ../` first to confirm no naming collisions with `../servicemonitor/`.

### Common Patterns
- Each file bundles Deployment + Service + (usually) ServiceMonitor in one manifest via `---` separators, rather than splitting across files like `../servicemonitor/` does.

## Dependencies

### Internal
- Exports metrics from `../../harbor`, `../../postgresql`, and services in `ns-db`/`ns-vault`.
- Feeds dashboards in `../grafana-dashboard/`.

### External
- `goharbor/harbor-exporter`, `quay.io/prometheuscommunity/postgres-exporter`, `oliver006/redis_exporter`, `giantswarm/vault-exporter`, `quay.io/argoproj/argocd` images.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
