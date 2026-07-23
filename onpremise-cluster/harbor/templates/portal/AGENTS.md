<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# portal

## Purpose
Templates for the Harbor Portal — the static Angular web UI, served by an nginx sidecar baked into the `goharbor/harbor-portal` image and configured via a mounted `nginx.conf`.

## Key Files

| File | Description |
| --- | --- |
| `deployment.yaml` | `Deployment`: mounts the `nginx.conf` ConfigMap and (when `internalTLS.enabled`) internal cert Secret; liveness/readiness probes hit `/` |
| `configmap.yaml` | `ConfigMap` `nginx.conf`: serves static assets from `/usr/share/nginx/html`, SPA fallback routing (`try_files ... /index.html`), gzip, no-cache headers on `index.html`; SSL block conditional on `internalTLS.enabled` |
| `service.yaml` | `Service`: single port (container port depends on `internalTLS.enabled`) |
| `tls.yaml` | Manual internal-TLS `Secret` (inactive — `internalTLS.enabled: false`) |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- Portal serves only static assets — there's no application env var wiring here (unlike `../core`/`../jobservice`), so changes to Portal behavior almost always mean changing the upstream `goharbor/harbor-portal` image tag in `../../values.yaml`, not editing these templates.
- The `location /devcenter-api-2.0` and SPA-fallback `location /` blocks in `configmap.yaml` are what make client-side routing and the Swagger API docs page work — don't remove them when adjusting nginx config for other reasons.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/portal/deployment.yaml`.

### Common Patterns
- See `../AGENTS.md`.

## Dependencies

### Internal
- Routed to via `../ingress/ingress.yaml` (path `/`) and referenced by `../nginx` (inactive) and `../core`'s `PORTAL_URL` config.

### External
- Image `goharbor/harbor-portal:v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
