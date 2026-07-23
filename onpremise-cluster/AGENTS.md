<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# onpremise-cluster

## Purpose
Manifests for the on-premise Kubernetes cluster: the private container registry (Harbor), CI server (Jenkins), monitoring stack (Grafana dashboards, Prometheus ServiceMonitors, metrics exporters), the relational database (PostgreSQL), object/block/file storage (Rook-Ceph), and secrets management (Vault). This cluster hosts the platform's operational and security-training backend infrastructure, distinct from the AWS-hosted `../cloud-cluster/` that serves end users.

## Key Files
(none — this directory only contains subdirectories)

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [harbor/](harbor/AGENTS.md) | Full Helm chart (vendored upstream `goharbor/harbor-helm` v1.14.0) for the private image registry |
| [jenkins/](jenkins/AGENTS.md) | Jenkins CI server StatefulSet, PVC, and Harbor pull secret |
| [monitoring/](monitoring/AGENTS.md) | Grafana dashboard ConfigMaps, Prometheus ServiceMonitors, and metrics-exporter workloads |
| [postgresql/](postgresql/AGENTS.md) | Shared PostgreSQL StatefulSet + init ConfigMap (backs both the app backend and Harbor) |
| [rook-ceph/](rook-ceph/AGENTS.md) | Rook-Ceph cluster definition, dashboard, and toolbox for cluster storage (`rook-ceph-fs` StorageClass consumers) |
| [vault/](vault/AGENTS.md) | HashiCorp Vault Deployment/Service for secrets management and AppRole-based injection into the backend |

## For AI Agents

### Working In This Directory
- This tier runs core infra with hardcoded node affinity to specific hosts (e.g. `guardians3`, `guardians4`, `guardians6`, `guardians7`) — check `nodeAffinity`/`nodeSelector` blocks before assuming a workload is portable across nodes.
- `rook-ceph-fs` is the default `storageClassName` used across this tier (Harbor PVCs, Jenkins, PostgreSQL) — changes to the Rook-Ceph cluster affect nearly every stateful workload here.
- Multiple manifests in this tree embed **plaintext credentials, tokens, or TLS private keys** directly (Harbor's `values.yaml` admin password, exporter `HARBOR_PASSWORD`/`REDIS_PASSWORD` env vars, Jenkins' base64 Harbor robot-account dockerconfigjson, PostgreSQL init SQL). Never commit new plaintext secrets — reference an existing `Secret`/`existingSecret` pattern or Vault instead, and flag any you touch.

### Testing Requirements
- Plain YAML directories: `kubectl apply --dry-run=client -f <file>`.
- `monitoring/` uses Kustomize: `kubectl kustomize onpremise-cluster/monitoring` (or `kustomize build .` from inside it).
- `rook-ceph/` uses Kustomize with `argocd.argoproj.io/sync-wave` patches — validate ordering with `kustomize build .` before assuming a flat apply works.
- `harbor/` is a Helm chart: `helm lint onpremise-cluster/harbor` and `helm template onpremise-cluster/harbor -f onpremise-cluster/harbor/values.yaml`.

### Common Patterns
- StatefulSets for anything with persistent local state (database, redis, trivy, jenkins); Deployments for stateless services (vault, exporters).
- Prometheus scraping is wired via `ServiceMonitor` CRDs labeled `release: prometheus` or `release: prometheus-grafana` (must match the label the `kube-prometheus-stack` Helm release watches — see `../argocd-apps/monitoring-app/prometheus-grafana.yaml`).

## Dependencies

### Internal
- `harbor/` is deployed by `../argocd-apps/harbor.yaml`; `monitoring/` by `../argocd-apps/monitoring-app/monitoring-config.yaml`.
- `postgresql/` backs both Harbor's external database config (`harbor/values.yaml` → `database.external`) and the cloud-cluster backend.
- `vault/` supplies AppRole credentials consumed by `../cloud-cluster/backend`.

### External
- Prometheus Operator CRDs (`ServiceMonitor`) — installed via the `kube-prometheus-stack` Helm chart referenced in `../argocd-apps/monitoring-app/prometheus-grafana.yaml`.
- Rook-Ceph operator (CRDs `CephCluster`, storage classes) — operator/CRD install manifests referenced by `rook-ceph/kustomization.yaml` are not present in this repo snapshot (see that directory's notes).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
