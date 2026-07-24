<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# 05-toolbox

## Purpose
The `rook-ceph-tools` Deployment: a single always-running debug pod with the `ceph`/`rados` CLI tools installed, used to inspect and administer the Ceph cluster interactively (`kubectl exec` into it) since Ceph itself has no separate management API exposed by default here.

## Key Files

| File | Description |
| --- | --- |
| `toolbox.yaml` | `Deployment` `rook-ceph-tools` (namespace `rook-ceph`), image `rook/ceph:v1.13.2`; entrypoint script writes `/etc/ceph/ceph.conf` and a keyring from the `rook-ceph-mon` Secret, then watches `mon-endpoints` for changes and rewrites the config live; runs as non-root (`runAsUser/Group: 2016`), drops all capabilities |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- This pod has **admin-level Ceph credentials** (reads the `rook-ceph-mon` Secret's `ceph-secret`/`ceph-username` keys — the cluster admin keyring). Anyone who can `kubectl exec` into this pod has full Ceph admin access; treat RBAC on `exec` into the `rook-ceph` namespace accordingly.
- The `watch_endpoints` loop in the entrypoint script re-writes `ceph.conf` whenever `mon-endpoints` changes, so the toolbox stays usable across mon failovers without a restart — don't "simplify" this script without preserving that behavior.
- `tolerations` for `node.kubernetes.io/unreachable` (5s) mean this pod reschedules quickly if its node goes down — intentional, since it's meant to be available for cluster debugging even during node issues.

### Testing Requirements
- `kubectl apply --dry-run=client -f toolbox.yaml`.
- To actually use it: `kubectl -n rook-ceph exec -it deploy/rook-ceph-tools -- ceph status` (or `ceph osd tree`, `ceph df`, etc.) — this is the primary way to verify `../03-cluster` is healthy.

### Common Patterns
- N/A — single-purpose debug Deployment.

## Dependencies

### Internal
- Talks to the cluster defined in `../03-cluster/cluster.yaml`; reads the `rook-ceph-mon` Secret and `rook-ceph-mon-endpoints` ConfigMap (both produced by the Rook operator, not defined in this repo).

### External
- `rook/ceph:v1.13.2` image.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
