<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# harbor

## Purpose
A vendored copy of the upstream **goharbor/harbor-helm** chart (v1.14.0, Harbor app version 2.10.0), configured via `values.yaml` for this cluster's environment: ingress at `harbor.example.com:30443`, external PostgreSQL (`../postgresql`), internal Redis, `rook-ceph-fs`-backed persistence, and Prometheus `ServiceMonitor` metrics enabled. Deployed by the ArgoCD Application `harbor` (`../../argocd-apps/harbor.yaml`) into the `harbor` namespace.

## Key Files

| File | Description |
| --- | --- |
| `Chart.yaml` | Helm chart metadata: name `harbor`, version `1.14.0`, appVersion `2.10.0`, upstream sources `goharbor/harbor` and `goharbor/harbor-helm` |
| `values.yaml` | This deployment's full configuration override: ingress host/TLS (embedded cert/key), NodePorts (30401/30402), `rook-ceph-fs` PVC storage classes, `harborAdminPassword: admin12345`, `secretKey: not-a-secure-key`, external Postgres pointing at `postgres.ns-db.svc.cluster.local`, internal Redis, Trivy scanner enabled, metrics/ServiceMonitor enabled with `release: prometheus` label, node anti-affinity excluding host `guardians7` on every component |
| `README.md` | Upstream chart README — install/config instructions and the full parameter reference table (generic to all harbor-helm users, not project-specific) |
| `.helmignore` | Standard Helm packaging excludes (`.github`, `docs`, `.git`, `test`, etc.) |
| `LICENSE` | Upstream Apache 2.0 license text |

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [templates/](templates/AGENTS.md) | Helm chart templates rendering all Harbor Kubernetes resources (Deployments, Services, Secrets, Ingress, TLS) |

## For AI Agents

### Working In This Directory
- **This is a vendored upstream chart** — prefer overriding behavior via `values.yaml` rather than hand-editing files under `templates/`. If a template genuinely needs to change, note that it diverges from upstream `harbor-helm` so future chart upgrades don't silently clobber the fix.
- `values.yaml` contains **multiple plaintext secrets committed to Git**: `harborAdminPassword: admin12345`, `secretKey: not-a-secure-key` (the 16-char encryption key Harbor uses for tokens), `database.external.password: harbor_user`, `registry.credentials.password: harbor_registry_password`, and a full base64 TLS cert+private key pair under `expose.tls.secret`. Treat this file as containing live credentials — do not paste its contents elsewhere, and prefer migrating to `existingSecret`/`existingSecretAdminPassword` references (which the chart already supports, see `templates/core/core-secret.yaml`) over adding more inline values.
- `nodeAffinity` on every component (`core`, `portal`, `jobservice`, `registry`, `trivy`, `nginx`, `exporter`) explicitly excludes host `guardians7` — that node is reserved for other workloads (Jenkins is pinned there, see `../jenkins/AGENTS.md`). Don't remove this affinity without checking for resource contention on that host.
- `expose.type: ingress` means the `nginx`/`clusterIP`/`nodePort`/`loadBalancer` template branches in `templates/nginx/` and related Service templates are effectively inert for this deployment — Harbor is reached via `templates/ingress/ingress.yaml` instead.

### Testing Requirements
- `helm lint .` from this directory.
- `helm template . -f values.yaml` to render and inspect the full manifest set before assuming a `values.yaml` change does what you expect — many templates have deep conditional branches (see `templates/AGENTS.md`).
- `helm template . -f values.yaml | kubectl apply --dry-run=client -f -` for a server-side-shaped validation.
- Because ArgoCD applies `helm: valueFiles: [values.yaml]` directly (`../../argocd-apps/harbor.yaml`), there's no separate "staging" values file — validate locally before committing.

### Common Patterns
- Every component follows the same template shape: Deployment/StatefulSet + ConfigMap (env + app config) + Secret + Service, gated by `{{- if <condition> }}` blocks keyed off `values.yaml` (e.g. `.Values.trivy.enabled`, `.Values.metrics.enabled`, `.Values.database.type`).
- `checksum/*` pod annotations on Deployments force a rolling restart when the referenced ConfigMap/Secret changes — see `templates/AGENTS.md` for the full pattern.

## Dependencies

### Internal
- `database.external` → `../postgresql` (database `registry`, user `harbor_user`).
- Persistence → `../rook-ceph` (`rook-ceph-fs` StorageClass).
- Metrics → scraped by `../monitoring/servicemonitor/harbor.yaml` and `../monitoring/workload/harbor-exporter.yaml`; visualized by `../monitoring/grafana-dashboard/harbor-dashboard.yaml`.
- Pulled from by `../jenkins` (via `harbor-secret` dockerconfigjson) and by `../../cloud-cluster/backend`/`frontend` image references.

### External
- Upstream chart: `goharbor/harbor-helm` v1.14.0.
- Images: `goharbor/harbor-core`, `harbor-jobservice`, `harbor-portal`, `registry-photon`, `harbor-registryctl`, `redis-photon`, `trivy-adapter-photon`, `harbor-exporter`, `nginx-photon`, all tag `v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
