<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# exporter

## Purpose
Templates for the `harbor-exporter` component, which exposes Harbor-internal metrics (project/repo/quota stats pulled from the DB and API) in Prometheus format. Active in this deployment since `../../values.yaml` sets `metrics.enabled: true`.

## Key Files

| File | Description |
| --- | --- |
| `exporter-dpl.yaml` | `Deployment` (guarded by `{{- if .Values.metrics.enabled}}`): runs `goharbor/harbor-exporter`, mounts internal-TLS certs when enabled, pulls DB/admin password from Secrets when `existingSecret` is configured |
| `exporter-cm-env.yaml` | `ConfigMap`: exporter port/path/cache settings, Redis URL for jobservice DB index, Harbor service host/port, DB connection details |
| `exporter-secret.yaml` | `Secret`: `HARBOR_ADMIN_PASSWORD`, `HARBOR_DATABASE_PASSWORD` (both only when no `existingSecret` is set in `../../values.yaml`) |
| `exporter-svc.yaml` | `Service`: single metrics port |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- This is distinct from the **separate, non-Helm** `harbor-exporter` Deployment in `../../../monitoring/workload/harbor-exporter.yaml` — that one is a standalone manifest with plaintext credentials, deployed via Kustomize into `ns-monitoring`; this one is the chart-native exporter deployed into the `harbor` namespace via Helm. They likely duplicate the same metrics — check which one Grafana's `harbor-dashboard.yaml` actually queries before assuming both are needed, and don't conflate the two when debugging.
- `exporter-secret.yaml` only populates values when `existingSecretAdminPassword`/`database.external.existingSecret` are unset in `../../values.yaml` — currently unset, so this Secret does hold plaintext-derived (base64) copies of the admin and DB passwords, sourced from `../../values.yaml`'s own plaintext values.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/exporter/exporter-dpl.yaml`.
- Confirm the `metrics.serviceMonitor` block in `../metrics/metrics-svcmon.yaml` actually picks up this Service's port name (`harbor.metricsPortName` helper) if debugging a missing Prometheus target.

### Common Patterns
- See `../AGENTS.md`.

## Dependencies

### Internal
- Reads from `../../../postgresql` (external DB) via the same `harbor.database.*` helpers as `../core`.
- Scraped by `../metrics/metrics-svcmon.yaml` (chart-wide ServiceMonitor) and potentially `../../../monitoring/servicemonitor/harbor.yaml`.

### External
- Image `goharbor/harbor-exporter:v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
