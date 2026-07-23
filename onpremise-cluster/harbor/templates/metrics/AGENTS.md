<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# metrics

## Purpose
A single chart-wide `ServiceMonitor` that tells the Prometheus Operator to scrape every Harbor component's metrics port in one shot, as an alternative/complement to the per-component ServiceMonitors defined outside the chart in `../../../monitoring/servicemonitor/harbor.yaml`.

## Key Files

| File | Description |
| --- | --- |
| `metrics-svcmon.yaml` | `ServiceMonitor` (guarded by `{{- if and .Values.metrics.enabled .Values.metrics.serviceMonitor.enabled }}`): selects Services matching `harbor.matchLabels`, scrapes the port named via `harbor.metricsPortName` (`http-metrics`/`https-metrics`), with configurable interval/relabelings/additionalLabels from `../../values.yaml`'s `metrics.serviceMonitor.*` |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `../../values.yaml` sets `metrics.serviceMonitor.additionalLabels.release: prometheus` — this must match whatever `serviceMonitorSelector` label the live `kube-prometheus-stack` Prometheus instance expects (see `../../../../argocd-apps/monitoring-app/prometheus-grafana.yaml`), or this ServiceMonitor is silently ignored.
- This is a **single** ServiceMonitor selecting all `harbor.matchLabels` Services (release + app name), whereas `../../../monitoring/servicemonitor/harbor.yaml` defines **four separate** ServiceMonitors (core/jobservice/registry/trivy) with `component`-specific selectors and `release: prometheus`. Both may be active simultaneously and scrape overlapping targets — check for duplicate Prometheus targets/series before assuming one supersedes the other.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/metrics/metrics-svcmon.yaml`.
- Cross-check against `../../../monitoring/servicemonitor/harbor.yaml` for overlap if debugging duplicate metrics or unexpected cardinality in Prometheus.

### Common Patterns
- Standard Prometheus Operator `ServiceMonitor` shape; unlike most per-component ServiceMonitors elsewhere in this repo, this one supports `metricRelabelings`/`relabelings` passthrough from values.

## Dependencies

### Internal
- Selects Services from every component directory under `../` that sets `component: <name>` labels via `harbor.labels`.

### External
- Prometheus Operator CRD `monitoring.coreos.com/v1/ServiceMonitor`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
