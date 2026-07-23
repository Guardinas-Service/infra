<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# jobservice

## Purpose
Templates for Harbor Jobservice, the async worker that executes replication, GC, retention, scanning-trigger, and webhook jobs, backed by a Redis-based job queue.

## Key Files

| File | Description |
| --- | --- |
| `jobservice-dpl.yaml` | `Deployment`: mounts a `config.yml` volume and a `job-logs` volume (PVC or emptyDir depending on persistence/logger config), `checksum/*` annotations for configmap/configmap-env/secret/secret-core/tls |
| `jobservice-cm.yaml` | `ConfigMap` `config.yml`: worker pool size (`maxJobWorkers`), Redis backend URL, job loggers (`file`/`database`/`stdout`), metrics, reaper timeouts |
| `jobservice-cm-env.yaml` | `ConfigMap` (env vars): Core/token/registry URLs, webhook retry/timeout settings, proxy, metrics, tracing, cache-layer Redis URL |
| `jobservice-pvc.yaml` | `PersistentVolumeClaim` for job logs — only created when persistence is enabled, no `existingClaim` is set, **and** `file` is among `jobservice.jobLoggers` |
| `jobservice-secrets.yaml` | `Secret`: `JOBSERVICE_SECRET` (inter-component auth, `lookup`-preserved across upgrades) and `REGISTRY_CREDENTIAL_PASSWORD` |
| `jobservice-svc.yaml` | `Service`: job API port plus metrics port when enabled |
| `jobservice-tls.yaml` | Manual internal-TLS `Secret` (inactive — `internalTLS.enabled: false`) |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `jobservice-pvc.yaml`'s three-way condition (`persistence.enabled` AND no `existingClaim` AND `"file"` in `jobLoggers`) means removing `file` from `../../values.yaml`'s `jobservice.jobLoggers` list silently switches job logs to an `emptyDir` (ephemeral, lost on pod restart) even though `persistence.enabled: true` — a common source of "why did my job logs disappear after a restart" confusion.
- `jobservice-cm.yaml`'s `reaper.max_update_hours`/`max_dangling_hours` control how long a stuck job is tolerated before being marked errored — these are operationally significant for long-running scans/replications, not arbitrary tuning knobs.
- `checksum/secret-core` in `jobservice-dpl.yaml` ties Jobservice's restart to `../core/core-secret.yaml`'s content (since Jobservice needs `CORE_SECRET` to authenticate to Core) — if adding a new cross-component dependency, follow this same checksum pattern rather than relying on eventual consistency.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/jobservice/jobservice-dpl.yaml`.
- If changing `jobLoggers`, verify with `kubectl get pvc -n harbor` whether the PVC is created/removed as expected, and check the Jobservice pod's mounted volume type (`kubectl describe pod`).

### Common Patterns
- See `../AGENTS.md`.

## Dependencies

### Internal
- Redis job queue via `harbor.redis.urlForJobservice` (→ `../redis`, since `redis.type: internal`).
- Talks to `../core`, `../registry` via URL helpers; shares `CORE_SECRET` with `../core/core-secret.yaml`.
- Job-log persistence backed by `../../../rook-ceph` (`rook-ceph-fs`) when enabled.

### External
- Image `goharbor/harbor-jobservice:v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
