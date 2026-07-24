<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# nginx-ingress

## Purpose
`Ingress` resources that route external HTTP(S) traffic on the cloud cluster to the backend and frontend Services, for both the production and dev domains.

## Key Files

| File | Description |
| --- | --- |
| `ingress.yaml` | `Ingress` `bee-guardians-ingress`: host `bee-guardians.com`, `/api` → `backend:80`, `/` → `frontend:80`; forces SSL redirect |
| `ingress-dev.yaml` | `Ingress` `bee-guardians-ingress-dev`: host `dev.bee-guardians.com`, `/api` → `backend-dev:80`, `/` → `frontend-dev:80`; forces SSL redirect |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- Both Ingresses use `ingressClassName: nginx` and the annotation `nginx.ingress.kubernetes.io/force-ssl-redirect: "true"` — this repo assumes an nginx ingress controller is already installed in the cluster (deployed separately, not by this directory).
- Path ordering matters for nginx ingress-controller path matching: `/api` is listed before `/` in both files — preserve that order if adding new paths so more specific prefixes aren't shadowed by `/`.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>`.
- After applying, confirm routing with `curl -H "Host: bee-guardians.com" http://<ingress-ip>/api/...` style checks, or check `kubectl get ingress -n ns-app` for the assigned address.

### Common Patterns
- `pathType: Prefix` for all rules; backend `service.name` + `service.port.number` referencing the Services defined in `../backend/` and `../frontend/`.

## Dependencies

### Internal
- Deployed by `../../argocd-apps/nginx-ingress.yaml`.
- References Services `backend`/`backend-dev` (`../backend/`) and `frontend`/`frontend-dev` (`../frontend/`).

### External
- An nginx Ingress Controller (`ingressClassName: nginx`) must be running in the cluster.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
