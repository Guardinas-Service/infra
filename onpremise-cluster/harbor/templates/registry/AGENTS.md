<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# registry

## Purpose
Templates for the Docker Registry v2 service (image blob storage/serving) and its `registryctl` sidecar (a control API Harbor Core uses to trigger GC and other registry-admin operations), packaged in one two-container Pod.

## Key Files

| File | Description |
| --- | --- |
| `registry-dpl.yaml` | `Deployment` with two containers (`registry`, `registryctl`); registry storage backend is templated from `../../values.yaml`'s `persistence.imageChartStorage.type` (`filesystem` here, backed by `rook-ceph-fs`); mounts htpasswd, config, TLS, and (conditionally) cloud-storage credential volumes |
| `registry-cm.yaml` | `ConfigMap` with two keys: `config.yml` (registry storage backend, Redis cache config, HTTP/TLS/debug/metrics, auth via htpasswd, optional CloudFront middleware) and `ctl-config.yml` (registryctl's own protocol/port/log config) |
| `registry-secret.yaml` | `Secret`(s): `REGISTRY_HTTP_SECRET`, `REGISTRY_REDIS_PASSWORD`, storage-backend credentials (Azure/GCS/S3/Swift/OSS — conditional on `imageChartStorage.type`), plus a separate `-htpasswd` Secret with the basic-auth credentials Core uses to talk to the registry |
| `registry-svc.yaml` | `Service`: registry port, controller port, metrics port |
| `registry-pvc.yaml` | `PersistentVolumeClaim` for registry blob storage — only when `persistence.enabled`, no `existingClaim`, and `imageChartStorage.type: filesystem` |
| `registry-tls.yaml` | Manual internal-TLS `Secret` (inactive — `internalTLS.enabled: false`) |
| `registryctl-cm.yaml` | Small `ConfigMap` holding only tracing env vars for registryctl |
| `registryctl-secret.yaml` | Small `Secret` holding only a tracing-related Jaeger password field (usually empty) |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `registry-secret.yaml`'s htpasswd Secret is generated via Helm's `htpasswd` function from `../../values.yaml`'s `registry.credentials.username`/`password` (`harbor_registry_user` / `harbor_registry_password`, plaintext in values) — this is the credential Harbor Core uses internally to authenticate to the Registry container; it's not meant to be used externally. Don't confuse it with the Harbor admin login.
- `registry-cm.yaml`'s storage backend block has a large `{{- else if eq $type "..." }}` chain (filesystem/azure/gcs/s3/swift/oss) — this deployment uses `filesystem` (backed by the `rook-ceph-fs`-mounted PVC from `registry-pvc.yaml`); changing `persistence.imageChartStorage.type` in `../../values.yaml` without also verifying the matching credentials block in `registry-secret.yaml` is populated will break image pushes at runtime, not at deploy time.
- `registry-dpl.yaml` and `registry-cm.yaml` both reference `.Values.persistence.imageChartStorage.filesystem.rootdirectory` (`/storage`) for the blob mount path — keep these in sync if ever changing storage layout.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/registry/registry-dpl.yaml`.
- After deploying, verify with a real `docker push`/`pull` against `harbor.example.com:30443` rather than trusting a clean `kubectl apply` — registry auth/storage misconfigurations typically surface only at push/pull time.

### Common Patterns
- See `../AGENTS.md`. Two-container Pod pattern (registry + registryctl) is unique to this component.

## Dependencies

### Internal
- Storage backed by `../../../rook-ceph` (`rook-ceph-fs`).
- Redis cache via `harbor.redis.urlForRegistry` (→ `../redis`).
- Shares `CORE_SECRET`/`JOBSERVICE_SECRET` with `../core`, `../jobservice` for registryctl auth.

### External
- Images `goharbor/registry-photon:v2.10.0`, `goharbor/harbor-registryctl:v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
