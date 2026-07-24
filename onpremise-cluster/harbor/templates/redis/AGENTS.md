<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# redis

## Purpose
Templates for Harbor's **internal** Redis instance, used as the shared cache/queue backend for Core, Jobservice, Registry, and Trivy. **Active** in this deployment — `../../values.yaml` sets `redis.type: internal`.

## Key Files

| File | Description |
| --- | --- |
| `statefulset.yaml` | `StatefulSet` (guarded by `{{- if eq .Values.redis.type "internal" -}}`): single replica, image `goharbor/redis-photon`, data volume from PVC (`rook-ceph-fs`) or `existingClaim` |
| `service.yaml` | `Service`: port 6379 |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- This Redis has **no authentication** (`harbor.redis.password` resolves to empty string for internal type, per `../_helpers.tpl`) — access control relies entirely on Kubernetes network policy/namespace isolation, not a Redis password. Don't assume `REDIS_PASSWORD`-style env vars apply here.
- Different Harbor components use different logical Redis DB indices on this same instance (`jobserviceDatabaseIndex: 1`, `registryDatabaseIndex: 2`, `trivyAdapterIndex: 5`, set in `../../values.yaml`'s `redis.internal.*`) — don't reuse an index for a new purpose without checking these values first.
- Single replica, no clustering/sentinel — a Redis restart briefly disrupts Jobservice's queue and Registry's cache layer for every Harbor component simultaneously.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/redis/statefulset.yaml`.
- `kubectl -n harbor exec -it <redis-pod> -- redis-cli ping` to verify liveness after changes.

### Common Patterns
- See `../AGENTS.md`.

## Dependencies

### Internal
- Storage backed by `../../../rook-ceph` (`rook-ceph-fs`) when persistence is enabled.
- Consumed by `../core`, `../jobservice`, `../registry`, `../trivy` via `harbor.redis.urlFor*` helpers in `../_helpers.tpl`.

### External
- Image `goharbor/redis-photon:v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
