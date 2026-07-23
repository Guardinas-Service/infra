<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# core

## Purpose
Templates for Harbor Core, the central API/business-logic service (auth, project/repo management, token issuance) that every other Harbor component and the nginx/ingress layer proxies to.

## Key Files

| File | Description |
| --- | --- |
| `core-dpl.yaml` | `Deployment`: mounts config/secret-key/token-private-key volumes, wires `CORE_SECRET`/`JOBSERVICE_SECRET`/DB/registry-credential env vars from Secrets, `checksum/*` annotations for configmap/secret/jobservice-secret/tls to trigger restarts on change |
| `core-cm.yaml` | `ConfigMap`: `app.conf` (Beego framework config) plus ~25 env-style keys (DB connection, service URLs for jobservice/registry/portal/trivy, Redis URLs, proxy settings, metrics config) |
| `core-secret.yaml` | `Secret`: `secretKey`, inter-component `secret`, token-signing `tls.key`/`tls.crt` (self-signed CA generated via `genCA`), `HARBOR_ADMIN_PASSWORD`, encrypted DB password, registry credential password, `CSRF_KEY` — most values fall back to `lookup`-based reuse of prior secrets across upgrades |
| `core-svc.yaml` | `Service`: exposes `http-web`/`https-web` port plus a metrics port when `.Values.metrics.enabled` |
| `core-tls.yaml` | Manual internal-TLS `Secret` (only when `internalTLS.certSource: manual`) |
| `core-pre-upgrade-job.yaml` | `batch/v1 Job` (`helm.sh/hook: pre-upgrade`) running `harbor_core -mode=migrate` — only when `.Values.enableMigrateHelmHook` is true (default false; DB migration normally runs inline in the core container on startup instead) |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `core-secret.yaml` is the most security-sensitive file in the chart: it holds the admin password, CSRF key, and the CA used to sign inter-service tokens. Its `lookup`-based fallback pattern means re-running `helm upgrade` without changing `../../values.yaml` won't rotate these — intentional, don't "fix" it into always-regenerating without understanding the operational impact (would invalidate all active sessions/tokens).
- `core-cm.yaml`'s `app.conf` sets `httpport` based on `internalTLS.enabled` (8443 vs 8080) — this must stay consistent with `core-dpl.yaml`'s `harbor.core.containerPort` helper output and `core-svc.yaml`'s target port.
- `core-pre-upgrade-job.yaml` is currently inert (`enableMigrateHelmHook: false` in `../../values.yaml`) — Harbor runs its own DB migration as part of the core container's normal startup instead. Don't assume enabling this hook is a no-op; it changes *when* migration runs relative to the rolling update.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/core/core-dpl.yaml` (etc.) to render just this component's output.
- After any secret/configmap change, confirm the `checksum/*` annotation in `core-dpl.yaml` actually changed in the rendered output — if a checksum reference points at the wrong file path, Harbor Core won't restart when config changes, and you'd be debugging a stale-config issue with no obvious cause.

### Common Patterns
- See `../AGENTS.md` for the shared component-template shape and checksum-annotation pattern.

## Dependencies

### Internal
- Reads DB config resolved via `../../_helpers.tpl`'s `harbor.database.*` helpers (pointing at `../../../../postgresql` since `database.type: external`).
- URL helpers reference `../jobservice`, `../registry`, `../portal`, `../../../trivy` (well, `../trivy`) Services.

### External
- Image `goharbor/harbor-core:v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
