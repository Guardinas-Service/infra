<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# nginx

## Purpose
Templates for Harbor's bundled reverse-proxy nginx, which fronts Core and Portal when Harbor is exposed via `clusterIP`/`nodePort`/`loadBalancer` instead of a Kubernetes `Ingress`. **Inactive in this deployment** — `../../values.yaml` sets `expose.type: ingress`, so `../ingress/ingress.yaml` handles routing directly to Core/Portal and every template here renders empty.

## Key Files

| File | Description |
| --- | --- |
| `deployment.yaml` | `Deployment` (guarded by `{{- if ne .Values.expose.type "ingress" }}`): proxies to `core`/`portal` upstreams, listens on 8080/8443/4443 |
| `configmap-http.yaml` | Plain-HTTP nginx config (active only when `expose.type != ingress` AND `expose.tls.enabled: false`) |
| `configmap-https.yaml` | HTTPS nginx config with SSL termination + HTTP→HTTPS redirect (active only when `expose.type != ingress` AND `expose.tls.enabled: true`) |
| `secret.yaml` | Auto-generated self-signed TLS `Secret` for this nginx (only when `harbor.autoGenCertForNginx` resolves true) |
| `service.yaml` | `Service` (ClusterIP/NodePort/LoadBalancer per `expose.type`) fronting the nginx Deployment |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- **Everything in this directory is dead weight for the current deployment.** If Harbor's external access ever needs to change from ingress to NodePort/LoadBalancer (e.g. removing dependency on the `nginx-onpremise` IngressClass), this is the directory to activate — but as of `../../values.yaml`, none of it renders.
- `configmap-http.yaml` and `configmap-https.yaml` are two nearly-identical nginx configs (HTTPS adds `ssl_certificate`/HSTS/cookie-Secure directives and a second HTTP→HTTPS-redirect `server` block) — if fixing a proxy bug, fix both, since only one is active at a time based on `expose.tls.enabled`.

### Testing Requirements
- To exercise: `helm template ../../ -f ../../values.yaml --set expose.type=nodePort -s templates/nginx/deployment.yaml` (or similar override) — testing against the live `values.yaml` as-is will always render nothing here.

### Common Patterns
- Nginx config templates embed `{{ template "harbor.core" . }}`/`{{ template "harbor.portal" . }}` upstream server names directly in the rendered `nginx.conf`, so a `checksum/configmap` annotation on `deployment.yaml` forces a restart whenever those resolve differently.

## Dependencies

### Internal
- Would proxy to `../core` and `../portal` Services if activated.

### External
- Image `goharbor/nginx-photon:v2.10.0`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
