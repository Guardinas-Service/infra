<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# monitoring

## Purpose
Kustomize-managed monitoring configuration for the on-premise cluster: Grafana dashboard ConfigMaps, Prometheus `ServiceMonitor` CRDs, and a few standalone exporter workloads. Deployed as a unit by the ArgoCD Application `monitoring-config` (`../../argocd-apps/monitoring-app/monitoring-config.yaml`) into namespace `ns-monitoring`.

## Key Files

| File | Description |
| --- | --- |
| `kustomization.yaml` | Kustomize root: sets `namespace: ns-monitoring` and lists all dashboard/ServiceMonitor/workload resources; `workload/argocd-server-metrics.yaml` and `workload/vault-exporter.yaml` are currently **commented out** (not deployed) |

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [grafana-dashboard/](grafana-dashboard/AGENTS.md) | ConfigMaps holding Grafana dashboard JSON, auto-discovered via the `grafana_dashboard` sidecar label |
| [servicemonitor/](servicemonitor/AGENTS.md) | Prometheus `ServiceMonitor` CRDs for ArgoCD, Ceph, Harbor, Jenkins, PostgreSQL, Redis, Vault |
| [workload/](workload/AGENTS.md) | Standalone exporter Deployments/Services (+ ServiceMonitors) for ArgoCD, Harbor, PostgreSQL, Redis, Vault metrics |

## For AI Agents

### Working In This Directory
- `kustomization.yaml` is the single source of truth for what's actually deployed — a file existing in a subdirectory does **not** mean it's live; check it's listed (and not commented out) here first. As of this writing, `workload/argocd-server-metrics.yaml` and `workload/vault-exporter.yaml` are excluded even though the files exist.
- There is overlap between `servicemonitor/redis.yaml` (a Deployment, despite the directory name) and `workload/redis-exporter.yaml` — both define a `redis-exporter` Deployment in `ns-db` but only `workload/redis-exporter.yaml` is referenced by `kustomization.yaml`. `servicemonitor/redis.yaml` appears to be dead/duplicate config; confirm before editing either.
- All ServiceMonitors targeting the `kube-prometheus-stack` release must carry the label the Prometheus Operator's `serviceMonitorSelector` expects (`release: prometheus-grafana` in most files here, `release: prometheus` in `servicemonitor/harbor.yaml` and `workload/harbor-exporter.yaml`'s embedded ServiceMonitor) — a mismatched label means Prometheus silently ignores it.

### Testing Requirements
- `kubectl kustomize .` (or `kustomize build .`) from this directory to render the full resource set and catch reference errors.
- `kubectl apply --dry-run=client -k .` for a dry-run against a cluster with the Prometheus Operator CRDs installed.
- After deploying, verify targets are being scraped via the Prometheus UI/API (`/api/v1/targets`) rather than assuming a `ServiceMonitor` object existing means it's working.

### Common Patterns
- Grafana dashboard ConfigMaps are labeled for the sidecar to auto-load (see `grafana-dashboard/AGENTS.md`).
- ServiceMonitors follow `spec.selector.matchLabels` + `spec.namespaceSelector.matchNames` + `spec.endpoints[].port` targeting a Service's named port.

## Dependencies

### Internal
- Deployed by `../../argocd-apps/monitoring-app/monitoring-config.yaml`.
- Scrapes targets across nearly every other on-premise directory: `../harbor`, `../jenkins`, `../postgresql`, `../vault`, `../rook-ceph`, plus the `argocd` namespace.

### External
- Prometheus Operator CRDs (`monitoring.coreos.com/v1` `ServiceMonitor`).
- The `kube-prometheus-stack` Grafana dashboard sidecar (watches `grafana_dashboard` labeled ConfigMaps).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
