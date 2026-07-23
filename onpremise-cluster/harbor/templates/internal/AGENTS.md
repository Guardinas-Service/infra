<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# internal

## Purpose
Single template that generates the shared internal-mTLS certificate authority and per-component leaf certificates (core, jobservice, registry, portal, and conditionally trivy) used for service-to-service TLS between Harbor components — the "internal TLS" feature, separate from the externally-facing ingress TLS.

## Key Files

| File | Description |
| --- | --- |
| `auto-tls.yaml` | Guarded by `{{- if and .Values.internalTLS.enabled (eq .Values.internalTLS.certSource "auto") }}`: generates one CA (`genCA "harbor-internal-ca"`) then a signed cert per component via `genSignedCert`, emitting one `kubernetes.io/tls` Secret per component in a single multi-document file |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- **Inactive in this deployment** — `../../values.yaml` sets `internalTLS.enabled: false`, so this template renders nothing and every component talks over plain HTTP internally (mirrored by `expose.tls` being the only TLS layer, terminated at the ingress). Don't assume any of the `INTERNAL_TLS_*` env vars or `*-internal-certs` volumes referenced in other component Deployments are populated — they're all inside `{{- if .Values.internalTLS.enabled }}` guards.
- If enabling `internalTLS`, note the CA and all leaf certs are generated **fresh on every `helm template`/`install` run** unless Helm's release-state caching keeps the rendered Secret stable across upgrades — verify certs don't unexpectedly rotate (breaking mTLS trust) on a routine `helm upgrade` before enabling this in a real environment.
- The trivy cert block only generates `{{- if and .Values.trivy.enabled}}` — nested inside the outer `internalTLS.enabled`/`certSource: auto` guard.

### Testing Requirements
- To exercise this template at all, render with an override: `helm template ../../ -f ../../values.yaml --set internalTLS.enabled=true --set internalTLS.certSource=auto -s templates/internal/auto-tls.yaml`.

### Common Patterns
- Uses Helm's `genCA`/`genSignedCert` sprig functions — self-contained, no external cert-manager dependency (compare to `../*/​*-tls.yaml` files, which are the `certSource: manual` alternative requiring externally-supplied cert material via `../../values.yaml`).

## Dependencies

### Internal
- Would supply certs consumed by `../core`, `../jobservice`, `../registry`, `../portal`, `../trivy` if `internalTLS.enabled: true`.

### External
- None beyond Helm's built-in crypto functions.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
