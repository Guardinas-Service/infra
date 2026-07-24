<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# postgresql

## Purpose
Shared PostgreSQL 15 instance for the on-premise cluster, running as a single-replica StatefulSet. It backs both the cloud-cluster backend app database (`guardian`) and Harbor's external database (`registry`), which is bootstrapped via an init script.

## Key Files

| File | Description |
| --- | --- |
| `statefulset.yaml` | `StatefulSet` `postgres` (namespace `ns-db`), image `postgres:15`, credentials from `postgres-secret`, data volume `pgdata-refresh` (10Gi, `ReadWriteMany`, `rook-ceph-fs`), mounts `postgres-initdb` ConfigMap at `/docker-entrypoint-initdb.d` |
| `configmap.yaml` | `ConfigMap` `postgres-initdb` (namespace `ns-db`): init SQL that creates user `harbor_user` and database `registry` owned by it — this is what makes Harbor's `database.external` config in `../harbor/values.yaml` work |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `configmap.yaml` embeds a **plaintext password** (`CREATE USER harbor_user WITH PASSWORD 'harbor_user'`) directly in the init SQL. This only runs once (on first Postgres init against an empty data dir) but the value is committed to Git in cleartext — don't add further credentials this way.
- `postgres-secret` (referenced by `statefulset.yaml` for `POSTGRES_USER`/`POSTGRES_PASSWORD`/`POSTGRES_DB`) is **not defined in this directory** — it must already exist in `ns-db` before this StatefulSet can start. Check for it before assuming a fresh deploy will work.
- This is a single-replica StatefulSet with no failover — treat it as the canonical source of truth for both app and Harbor data; back up before destructive schema changes.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>`.
- After changing `configmap.yaml`, note that Postgres only re-runs init scripts against an **empty** data directory — changes won't retroactively apply to an existing volume; you'd need to run the SQL manually against the live DB.

### Common Patterns
- `storageClassName: rook-ceph-fs`, `accessModes: [ReadWriteMany]` — consistent with other stateful workloads in this cluster tier.

## Dependencies

### Internal
- Storage backed by `../rook-ceph`.
- Consumed by `../../cloud-cluster/backend` (`DB_HOST=postgres.ns-db.svc.cluster.local`) and `../harbor` (`database.external.host` in `harbor/values.yaml`).
- Scraped by `../monitoring/workload/postgres-exporter.yaml`.

### External
- `postgres:15` official image.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
