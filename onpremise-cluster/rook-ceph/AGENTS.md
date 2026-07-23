<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# rook-ceph

## Purpose
Rook-Ceph storage cluster configuration providing the `rook-ceph-fs` StorageClass consumed throughout the on-premise tier (Harbor, Jenkins, PostgreSQL). Managed via Kustomize with ArgoCD sync-wave ordering so CRDs/operator/cluster/storage-classes/toolbox apply in the correct sequence.

## Key Files

| File | Description |
| --- | --- |
| `kustomization.yaml` | Kustomize root: `commonLabels.argocd.argoproj.io/instance: rook-ceph`; lists 8 resources across `00-crds/`, `01-common/`, `02-operator/`, `03-cluster/`, `04-storageclass/`, `05-toolbox/`; patches add `argocd.argoproj.io/sync-wave` annotations (0 for CRDs/Namespace, 1 for operator Deployment, 2 for CephCluster, 3 for StorageClasses, 4 for the tools Deployment) |

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [03-cluster/](03-cluster/AGENTS.md) | `CephCluster` CRD instance and the Ceph dashboard NodePort Service |
| [05-toolbox/](05-toolbox/AGENTS.md) | `rook-ceph-tools` debug Deployment for running `ceph`/`rados` CLI commands against the cluster |

## For AI Agents

### Working In This Directory
- **`kustomization.yaml` references `00-crds/crds.yaml`, `01-common/common.yaml`, `02-operator/operator.yaml`, and `04-storageclass/{rbd,cephfs}-storageclass.yaml` — none of these directories exist in this repo snapshot.** Only `03-cluster/` and `05-toolbox/` are present. This means `kustomize build .` will currently fail with a missing-resource error. Either those directories were removed accidentally, live in a separate untracked location, or the operator/CRDs/storageclasses are installed out-of-band (e.g. via a separate Helm release) and this Kustomization is aspirational/incomplete. Confirm with whoever owns cluster provisioning before assuming this directory is deployable as-is.
- The `argocd.argoproj.io/sync-wave` patches encode a strict dependency order (CRDs → operator → CephCluster → StorageClasses → toolbox). If adding new resources, assign a sync-wave consistent with where they fit in that sequence — applying out of order can deadlock (e.g. a CephCluster before the operator's CRDs exist).

### Testing Requirements
- `kubectl kustomize .` — expect this to fail today given the missing `00-crds/`, `01-common/`, `02-operator/`, `04-storageclass/` paths (see above); treat a fix to that as a prerequisite for any other validation here.
- Once resolvable, `kubectl apply --dry-run=client -k .` against a cluster with Rook-Ceph CRDs installed.

### Common Patterns
- Kustomize `patches` with `target`/`patch` (JSON Patch `op: add`) used purely to inject ArgoCD sync-wave annotations — a reusable pattern if more ordered resources are added.

## Dependencies

### Internal
- Provides the `rook-ceph-fs` StorageClass used by `../harbor`, `../jenkins`, `../postgresql`.
- Dashboard/toolbox scraped or referenced by `../monitoring/servicemonitor/ceph.yaml` and `../monitoring/grafana-dashboard/ceph-dashboard.yaml`.

### External
- Rook-Ceph operator, image `quay.io/ceph/ceph:v17.2.6` (cluster), `rook/ceph:v1.13.2` (toolbox).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
