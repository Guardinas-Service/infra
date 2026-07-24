<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# grafana-dashboard

## Purpose
`ConfigMap` objects that each embed a Grafana dashboard JSON model in their `data`. The `kube-prometheus-stack` Grafana sidecar auto-discovers and loads any ConfigMap labeled `grafana_dashboard: "1"` in `ns-monitoring` (see the sidecar config in `../../../argocd-apps/monitoring-app/prometheus-grafana.yaml`), so dropping a new file here (and listing it in `../kustomization.yaml`) is enough to publish a new dashboard — no Grafana UI interaction needed.

## Key Files

| File | Description |
| --- | --- |
| `argocd-dashboard.yaml` | ConfigMap `argocd-dashboard` — Grafana dashboard JSON for ArgoCD metrics |
| `ceph-dashboard.yaml` | ConfigMap `ceph-dashboard` — Grafana dashboard JSON for Rook-Ceph cluster metrics |
| `harbor-dashboard.yaml` | ConfigMap `harbor-dashboard` — Grafana dashboard JSON for Harbor registry metrics |
| `jenkins-dashboard.yaml` | ConfigMap `jenkins-dashboard` — Grafana dashboard JSON for Jenkins metrics |
| `multi-node-dashboard.yaml` | ConfigMap `multi-node-dashboard` — Grafana dashboard JSON for cluster/node-level metrics |
| `postgres-dashboard.yaml` | ConfigMap `postgres-dashboard` — Grafana dashboard JSON for PostgreSQL metrics |
| `redis-dashboard.yaml` | ConfigMap `redis-dashboard` — Grafana dashboard JSON for Redis metrics |
| `vault-dashboard.yaml` | ConfigMap `vault-dashboard` — Grafana dashboard JSON for Vault metrics |

All eight share the same shape: `apiVersion: v1`, `kind: ConfigMap`, `metadata.namespace: ns-monitoring`, and a `data` key holding the raw dashboard JSON export.

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- These files are typically exported from Grafana's UI ("Export dashboard JSON") and pasted into the ConfigMap `data` — edit the JSON directly here only for small tweaks (panel titles, thresholds); for structural changes, edit in Grafana and re-export to keep the JSON model internally consistent (panel IDs, datasource refs, grid positions).
- Each dashboard's JSON typically references a Prometheus datasource by UID or name — if the datasource name/UID in the `kube-prometheus-stack` release changes, all eight dashboards may break silently (panels show "datasource not found").
- New dashboards must both (a) exist as a file here with the `grafana_dashboard` label, and (b) be added to `../kustomization.yaml`'s resource list, or they won't deploy.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>` to validate the ConfigMap YAML wraps valid JSON (a malformed `data` block still applies as a ConfigMap but Grafana will fail to parse the dashboard).
- After deploying, confirm the dashboard appears in Grafana's UI under the sidecar-managed folder — a missing label or omitted Kustomize reference won't error at `kubectl apply` time.

### Common Patterns
- One ConfigMap per dashboard, named `<service>-dashboard`, always in `ns-monitoring`.

## Dependencies

### Internal
- Loaded by the Grafana instance deployed via `../../../argocd-apps/monitoring-app/prometheus-grafana.yaml`.
- Panels query metrics produced by `../servicemonitor/` and `../workload/` scrape targets.

### External
- Grafana's ConfigMap-sidecar dashboard-loading mechanism (part of the `kube-prometheus-stack` / `grafana` Helm chart).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
