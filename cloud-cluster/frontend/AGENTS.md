<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# frontend

## Purpose
Kubernetes manifests for the React (Vite) frontend static site, in production and dev variants.

## Key Files

| File | Description |
| --- | --- |
| `deployment.yaml` | Prod `Deployment` `frontend` (namespace `ns-app`, 2 replicas), image `harbor.example.com:30443/guardians/frontend:5890de1`, port 80, `serviceAccountName: default` |
| `deployment-dev.yaml` | Dev `Deployment` `frontend-dev`, image tag `5902fd2`, otherwise identical shape |
| `service.yaml` | `Service` `frontend` (ClusterIP, port 80 → 80) |
| `service-dev.yaml` | `Service` `frontend-dev` (ClusterIP, port 80 → 80) |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- No env vars, no ConfigMap — this is a purely static build served on port 80 inside the container (image bakes in the built assets). Runtime configuration for the frontend, if any, is compiled in at image build time, not injected here.
- Keep `deployment.yaml`/`deployment-dev.yaml` structurally identical apart from name suffix and image tag.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>` for each manifest.

### Common Patterns
- `revisionHistoryLimit: 3`, `imagePullPolicy: IfNotPresent`, 2 replicas, `type: ClusterIP` Service — same shape as `../backend/` but simpler (no RBAC, no env vars).

## Dependencies

### Internal
- Deployed by `../../argocd-apps/frontend.yaml`.
- Routed to by `../nginx-ingress/ingress.yaml` (path `/`).

### External
- Harbor registry image `guardians/frontend`.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
