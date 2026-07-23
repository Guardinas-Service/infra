<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# Guardians-Infra

## Purpose
GitOps repository for **BeeGuardians**, a hybrid-cloud Kubernetes infrastructure for a security-training platform. ArgoCD watches this repo and syncs its manifests to two clusters: a **cloud cluster** (AWS EC2-hosted, running the Spring Boot backend, React frontend, and nginx ingress) and an **on-premise cluster** (VM-hosted, running Harbor registry, Jenkins CI, Prometheus/Grafana monitoring, PostgreSQL, Redis, Vault, and Rook-Ceph storage). All infrastructure changes are made by editing YAML/Helm files here and letting ArgoCD apply them — there is no manual `kubectl apply` workflow in normal operation.

## Key Files

| File | Description |
| --- | --- |
| `README.md` | Korean-language project overview: stack table, cluster layout, GitOps workflow, security/HA strategy, roadmap |

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [argocd-apps/](argocd-apps/AGENTS.md) | ArgoCD `Application`/Kustomization manifests that point ArgoCD at the other directories in this repo |
| [cloud-cluster/](cloud-cluster/AGENTS.md) | Manifests deployed to the AWS-hosted cloud cluster: backend, frontend, nginx-ingress |
| [onpremise-cluster/](onpremise-cluster/AGENTS.md) | Manifests deployed to the on-premise cluster: Harbor, Jenkins, monitoring, PostgreSQL, Rook-Ceph, Vault |

## For AI Agents

### Working In This Directory
- This is a **GitOps source of truth** — ArgoCD auto-syncs (`prune: true`, `selfHeal: true` on most Applications), so any manifest committed to the tracked branch (`dev` for most apps, `feat/monitoring` for the monitoring app) is applied to a live cluster. Treat edits as production changes, not drafts.
- Namespaces, node hostnames (e.g. `guardians3`–`guardians7`), and internal service DNS names (e.g. `postgres.ns-db.svc.cluster.local`) are real cluster topology — don't rename them without checking what depends on them.
- Several files in this tree contain plaintext credentials, tokens, or private keys committed directly to Git (see the harbor chart's `values.yaml`, the jobservice `secret.yaml`'s base64 dockerconfigjson, and various exporter Deployments). Never add new plaintext secrets; prefer Kubernetes `Secret` objects sourced from a vault/CI pipeline, and flag existing ones rather than propagating the pattern.

### Testing Requirements
- Validate YAML syntax before committing: `kubectl apply --dry-run=client -f <file>` (requires a kubeconfig, or use `--dry-run=client -f - < file` against any cluster with the right CRDs installed for ArgoCD/Rook-Ceph/Prometheus Operator resources).
- For the Harbor Helm chart under `onpremise-cluster/harbor/`, use `helm lint` and `helm template` (see that directory's AGENTS.md).
- For `kustomization.yaml`-driven directories (`argocd-apps/monitoring-app/`, `onpremise-cluster/monitoring/`, `onpremise-cluster/rook-ceph/`), validate with `kustomize build .` or `kubectl kustomize .`.
- There is no CI pipeline in this repo for infra validation — ArgoCD's own sync/health status after a merge is the practical test.

### Common Patterns
- Every ArgoCD `Application` manifest (`argocd-apps/*.yaml`) points `spec.source.path` at a directory in this repo and `spec.destination` at one of the two clusters; `syncPolicy.automated` with `prune`/`selfHeal` is the norm.
- Cloud-cluster workloads follow `deployment.yaml` + `service.yaml` (+ `-dev` variants for the dev environment) per app.
- On-premise workloads mix raw manifests (Jenkins, PostgreSQL, Vault, monitoring) with a full upstream-derived Helm chart (Harbor).

## Dependencies

### Internal
- `argocd-apps/` targets `cloud-cluster/` and `onpremise-cluster/` by relative path — keep directory renames in sync across both.

### External
- ArgoCD (GitOps controller, out-of-repo)
- Helm v3 (for the Harbor chart)
- Prometheus Operator CRDs (`ServiceMonitor`) — used throughout `onpremise-cluster/monitoring/`
- Rook-Ceph operator CRDs (`CephCluster`) — used in `onpremise-cluster/rook-ceph/`

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
