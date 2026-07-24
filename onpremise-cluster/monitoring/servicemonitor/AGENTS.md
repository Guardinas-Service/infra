<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# servicemonitor

## Purpose
Prometheus Operator `ServiceMonitor` CRDs that tell the `kube-prometheus-stack` Prometheus instance which Services to scrape for metrics, across ArgoCD, Rook-Ceph, Harbor, Jenkins, and PostgreSQL. (Redis and Vault exporters are defined as full workloads in `../workload/` instead, despite this directory also containing a `redis.yaml`.)

## Key Files

| File | Description |
| --- | --- |
| `argocd.yaml` | `ServiceMonitor` `argocd`: scrapes Services labeled `app.kubernetes.io/name: argocd-server` in the `argocd` namespace, port `metrics`, path `/metrics`, 30s interval |
| `ceph.yaml` | `ServiceMonitor` `rook-ceph`: scrapes `app: rook-ceph-mgr` in namespace `rook-ceph`, port `http-metrics` |
| `harbor.yaml` | Four `ServiceMonitor`s (`harbor-core`, `harbor-jobservice`, `harbor-registry`, `harbor-trivy`) scraping the `harbor` namespace by `component` label, `release: prometheus` |
| `jenkins.yaml` | `ServiceMonitor` `jenkins`: scrapes `app: jenkins` in `ns-devops`, port `http`, path `/prometheus` |
| `postgres.yaml` | `ServiceMonitor` `postgres-exporter`: scrapes `app: postgres-exporter` in `ns-monitoring`, port `metrics` |
| `redis.yaml` | **Not a ServiceMonitor** — a `Deployment` + `Service` defining a `redis-exporter` in `ns-db`, duplicating `../workload/redis-exporter.yaml`. Not referenced by `../kustomization.yaml`; appears to be leftover/dead config despite the directory name |
| `vault.yaml` | `ServiceMonitor` `vault-exporter`: scrapes `app: vault-exporter` in `ns-vault`, port `http`, path `/metrics` |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `redis.yaml` breaks the directory's naming convention (it's a workload, not a ServiceMonitor) and is not wired into `../kustomization.yaml`. Don't assume it's deployed; if you need to change the Redis exporter, edit `../workload/redis-exporter.yaml` instead, and consider deleting this duplicate once confirmed unused.
- `harbor.yaml`'s four ServiceMonitors use `release: prometheus` while most other files in this directory use `release: prometheus-grafana` — confirm which label the live `kube-prometheus-stack` release's `serviceMonitorSelector` actually matches before assuming a new file with either label will be picked up (the chart's `prometheusSpec.serviceMonitorSelectorNilUsesHelmValues: false` in `../../../argocd-apps/monitoring-app/prometheus-grafana.yaml` means the selector is explicit, not "match everything").

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>`.
- Confirm the target Service actually exposes the named port referenced in `spec.endpoints[].port` — a mismatched port name is a silent scrape failure, not an apply-time error.

### Common Patterns
- `spec.selector.matchLabels` + `spec.namespaceSelector.matchNames` + `spec.endpoints` — standard Prometheus Operator ServiceMonitor shape, `interval: 30s` throughout.

## Dependencies

### Internal
- Targets Services in `../../harbor`, `../../jenkins`, `../../postgresql`, `../../vault`, `../../rook-ceph`, and the cluster's `argocd` namespace.

### External
- Prometheus Operator CRD `monitoring.coreos.com/v1/ServiceMonitor`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
