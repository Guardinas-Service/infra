<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# ingress

## Purpose
The `Ingress` resource that exposes Harbor externally (core API, portal UI, chartrepo, registry v2 API) — the active exposure mechanism for this deployment since `../../values.yaml` sets `expose.type: ingress`, plus an auto-generated TLS Secret used only when `expose.tls.certSource: auto`.

## Key Files

| File | Description |
| --- | --- |
| `ingress.yaml` | `Ingress` (guarded by `{{- if eq .Values.expose.type "ingress" }}`): routes `/api`, `/service`, `/v2`, `/chartrepo`, `/c` to Core, and `/` to Portal; path style adapts to `expose.ingress.controller` (`gce`/`ncp`/default); API version adapts to `expose.ingress.kubeVersionOverride`; TLS block references `harbor.tlsCoreSecretForIngress` |
| `secret.yaml` | Auto-generated self-signed TLS `Secret` (only when `harbor.autoGenCertForIngress` resolves true) — **inactive here**, since `../../values.yaml` sets `expose.tls.certSource: secret` with an explicit cert/key instead |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- The actual TLS certificate/key used by this deployment's Ingress live in `../../values.yaml` under `expose.tls.secret` (base64-embedded), referenced by name via `harbor.tlsCoreSecretForIngress` → `expose.tls.secret.secretName: harbor-tls`. `ingress/secret.yaml` in this directory does **not** produce that Secret — it's the auto-gen path, which is inactive. If the Harbor URL's cert needs rotating, edit `../../values.yaml`, not this file.
- `expose.ingress.className: nginx-onpremise` in `../../values.yaml` means this Ingress targets a specific ingress controller instance — confirm that IngressClass exists in the on-premise cluster before assuming a fresh deploy will get an address.
- The path-rewrite variables (`.api_path`, `.portal_path`, etc.) are set via Helm's `set` function directly on the top-level context (`$`) at the top of `ingress.yaml` — this is a stateful-mutation pattern unusual for Helm templates; don't refactor without understanding both branches (`<1.19` vs current API) still need those variables populated identically.

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/ingress/ingress.yaml`.
- `kubectl apply --dry-run=client` the rendered output against a cluster with the `nginx-onpremise` IngressClass to catch class-mismatch issues early.

### Common Patterns
- See `../AGENTS.md`.

## Dependencies

### Internal
- Routes to `../core` (`harbor.core`/`harbor.core.servicePort`) and `../portal` (`harbor.portal`/`harbor.portal.servicePort`) Services.

### External
- An nginx-class ingress controller registered as `nginx-onpremise` in the on-premise cluster (separate from the `../../../../cloud-cluster/nginx-ingress` controller, which serves the cloud cluster).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
