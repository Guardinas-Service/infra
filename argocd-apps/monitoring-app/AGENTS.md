<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# monitoring-app

## Purpose
ArgoCD Applications (plus a Kustomization grouping them) that deploy the on-premise monitoring stack: the upstream `kube-prometheus-stack` Helm chart (Prometheus + Grafana) and this repo's own monitoring config (`../../onpremise-cluster/monitoring`).

## Key Files

| File | Description |
| --- | --- |
| `kustomization.yaml` | Groups `prometheus-grafana.yaml` and `monitoring-config.yaml` as a single resource list |
| `prometheus-grafana.yaml` | ArgoCD Application deploying the external Helm chart `kube-prometheus-stack` v57.0.2 from `prometheus-community` repo; sets Grafana admin password, NodePort `30601`, enables the dashboard sidecar (label `grafana_dashboard: "1"`), and Prometheus NodePort service; namespace `ns-monitoring` |
| `monitoring-config.yaml` | ArgoCD Application syncing `onpremise-cluster/monitoring` (this repo's dashboards/ServiceMonitors/exporters) to namespace `ns-monitoring`, branch `feat/monitoring` |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `prometheus-grafana.yaml` inlines a **plaintext Grafana admin password** (`grafana.adminPassword`) directly in the Helm values block. Do not add further plaintext credentials here — this one is a known, pre-existing exception to fix opportunistically, not a pattern to copy.
- `monitoring-config.yaml` tracks branch `feat/monitoring`, not `dev` like most other Applications in this repo — verify which branch is live before assuming a change to `onpremise-cluster/monitoring` is deployed.
- `ignoreDifferences` on `prometheus-grafana.yaml` exempts the Prometheus/Alertmanager/PrometheusAgent CRDs from diffing — expected, since the chart manages CRD versions independently of ArgoCD's view.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>` for each Application manifest.
- `kubectl kustomize .` to confirm the Kustomization resolves both resources.
- Changes to Helm `values` under `prometheus-grafana.yaml` should be checked against the `kube-prometheus-stack` chart's actual `values.yaml` schema for the pinned version (57.0.2) before committing — malformed keys fail silently at Helm template time.

### Common Patterns
- Same ArgoCD Application shape as `../` (namespace `argocd`, `project: default`, automated sync with `CreateNamespace=true`).

## Dependencies

### Internal
- `monitoring-config.yaml` → `../../onpremise-cluster/monitoring`

### External
- Helm repo `https://prometheus-community.github.io/helm-charts`, chart `kube-prometheus-stack`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
