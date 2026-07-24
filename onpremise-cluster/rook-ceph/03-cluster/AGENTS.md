<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# 03-cluster

## Purpose
The `CephCluster` custom resource that defines the actual Ceph storage cluster topology (mon count, OSD device layout, per-node disk assignment), plus the NodePort Service exposing the Ceph Manager dashboard.

## Key Files

| File | Description |
| --- | --- |
| `cluster.yaml` | `CephCluster` `rook-ceph` (namespace `rook-ceph`): Ceph image `quay.io/ceph/ceph:v17.2.6`, 3 mons, dashboard enabled, OSDs on device `sdb` across nodes `guardians3`, `guardians4`, `guardians6`, `guardians7`; `osdsPerDevice: 1`, `databaseSizeMB`/`journalSizeMB: 1024`, `osdMemoryTarget: 4096` |
| `dashboard.yaml` | `Service` `rook-ceph-mgr-dashboard` (NodePort): port 7000 → nodePort `30201`, selector `app: rook-ceph-mgr` |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `cluster.yaml`'s `storage.nodes` list is an explicit, hand-maintained device map (`guardians3/4/6/7`, device `sdb`) — this is **not** `useAllNodes`/`useAllDevices`, so adding a new storage node to the physical/VM cluster requires manually adding an entry here, or Rook won't provision OSDs on it.
- Changing `mon.count` or removing a node from `storage.nodes` on a live cluster is a destructive/high-risk operation (can affect quorum or trigger data rebalancing) — this is infrastructure state, not a stateless config toggle. Confirm cluster health (`ceph status` via `../05-toolbox`) before and after any change.
- `dashboard.yaml`'s NodePort `30201` is unauthenticated at the network level (Ceph dashboard has its own login, but the port is reachable cluster-wide) — be mindful before changing `type: NodePort` to something more exposed.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>` against a cluster with the `ceph.rook.io/v1` CRD installed.
- After applying `cluster.yaml`, monitor with `kubectl -n rook-ceph get cephcluster rook-ceph -o yaml` (status conditions) and via `../05-toolbox` (`ceph status`, `ceph osd tree`) rather than assuming a clean `kubectl apply` means the cluster is healthy — Ceph reconciliation is asynchronous.

### Common Patterns
- N/A — this is cluster-topology configuration, not a repeated app pattern.

## Dependencies

### Internal
- Requires the Rook operator and CRDs referenced by `../kustomization.yaml` (see that directory's note about missing `00-crds`/`02-operator` paths).
- Consumed by `../05-toolbox` (talks to this cluster) and `../../monitoring/servicemonitor/ceph.yaml` / `../../monitoring/grafana-dashboard/ceph-dashboard.yaml`.

### External
- `quay.io/ceph/ceph:v17.2.6`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
