<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# database

## Purpose
Templates for Harbor's **internal** PostgreSQL database. In this deployment they are inert placeholders: `../../values.yaml` sets `database.type: external`, pointing Harbor at the shared PostgreSQL instance in `../../../postgresql` instead, so every template in this directory renders empty.

## Key Files

| File | Description |
| --- | --- |
| `database-ss.yaml` | `StatefulSet` (guarded by `{{- if eq .Values.database.type "internal" -}}`): would run `goharbor/harbor-db`, with init containers migrating/permission-fixing the data directory for PSP compatibility |
| `database-secret.yaml` | `Secret` holding `POSTGRES_PASSWORD` (internal-only) |
| `database-svc.yaml` | `Service` exposing port 5432 (internal-only) |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- **These templates render nothing in this deployment.** Don't debug "why isn't the internal Harbor database running" by looking here — check `../../values.yaml`'s `database.type` first; it's `external`, pointed at `../../../postgresql`.
- If ever switching `database.type` back to `internal`, note `database-ss.yaml`'s init containers exist specifically to migrate data from an old flat `/var/lib/postgresql/data` layout into a `pgdata` subdirectory (for PodSecurityPolicy/fsGroup compatibility) — don't remove them assuming they're dead code, they matter for upgrades from older chart versions.

### Testing Requirements
- N/A while `database.type: external` — any test of this directory's templates should first flip `database.type` in a scratch values override, not the live `../../values.yaml`.

### Common Patterns
- See `../AGENTS.md`.

## Dependencies

### Internal
- Currently superseded by `../../../postgresql` (external database).

### External
- Would use `goharbor/harbor-db` image if enabled (tag not pinned in `../../values.yaml`'s internal block since it's unused).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
