<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# argocd-apps

## Purpose
ArgoCD `Application` (and one nested Kustomization) manifests that tell ArgoCD what to deploy, from where, and to which cluster. Each file here is a control-plane object applied to the `argocd` namespace — it does not itself contain workload YAML, it points at a path elsewhere in this repo (or an external Helm repo) and a target cluster/namespace.

## Key Files

| File | Description |
| --- | --- |
| `backend.yaml` | ArgoCD Application `backend`: syncs `cloud-cluster/backend` to the cloud cluster (`10.100.0.21:6443`), namespace `ns-app`, branch `dev` |
| `frontend.yaml` | ArgoCD Application `frontend`: syncs `cloud-cluster/frontend` to the cloud cluster, namespace `ns-app`, branch `dev` |
| `nginx-ingress.yaml` | ArgoCD Application `nginx-ingress`: syncs `cloud-cluster/nginx-ingress` to the cloud cluster, namespace `ingress-nginx`, branch `dev` |
| `harbor.yaml` | ArgoCD Application `harbor`: syncs the `onpremise-cluster/harbor` Helm chart to `https://kubernetes.default.svc` (in-cluster), namespace `harbor`; includes `ignoreDifferences` for jobservice/registry/core Deployment checksum annotations to avoid perpetual diffs |

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [monitoring-app/](monitoring-app/AGENTS.md) | Kustomization + ArgoCD Applications for the on-premise monitoring stack config and the `kube-prometheus-stack` Helm release |

## For AI Agents

### Working In This Directory
- All Applications here use `syncPolicy.automated` with `prune: true` and `selfHeal: true` — adding or editing a file takes effect on the live cluster automatically once merged to the tracked branch. Deleting a file here also deletes the corresponding workload from the cluster on next sync.
- `spec.source.targetRevision` differs per file (`dev` here, `feat/monitoring` in `monitoring-app/monitoring-config.yaml`) — check the branch before assuming a change is live.
- `harbor.yaml`'s `ignoreDifferences` block is load-bearing: Harbor's Helm templates regenerate checksum annotations on secrets/configmaps every render, which would otherwise cause ArgoCD to report permanent OutOfSync. Don't remove it without understanding why it's there.

### Testing Requirements
- Validate each Application manifest with `kubectl apply --dry-run=client -f <file>` against a cluster with the ArgoCD CRDs installed (`argoproj.io/v1alpha1`).
- After editing, confirm the referenced `spec.source.path` still exists in this repo and the `targetRevision` branch is correct — ArgoCD will otherwise fail to sync with a clear error in its UI/CLI (`argocd app get <name>`).

### Common Patterns
- Standard shape: `metadata.namespace: argocd`, `spec.project: default`, `spec.source.repoURL` pointing at this repo (or an external Helm chart repo for `monitoring-app/prometheus-grafana.yaml`), `spec.destination` with a `server` + `namespace`, and `spec.syncPolicy.automated` with `CreateNamespace=true`.

## Dependencies

### Internal
- Each file's `spec.source.path` references a sibling top-level directory (`cloud-cluster/*` or `onpremise-cluster/*`).

### External
- ArgoCD (`argoproj.io/v1alpha1` CRDs)
- `harbor.yaml` deploys the Helm chart at `onpremise-cluster/harbor`

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
