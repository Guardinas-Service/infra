<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# cloud-cluster

## Purpose
Raw Kubernetes manifests for the workloads running on the AWS EC2-hosted cloud cluster: the Spring Boot backend API, the React (Vite) frontend, and the nginx Ingress rules that route external traffic to both. Everything here is deployed into the `ns-app` namespace (except `nginx-ingress`, which the ArgoCD Application places in `ingress-nginx`) and synced by the `backend`, `frontend`, and `nginx-ingress` ArgoCD Applications in `../argocd-apps/`.

## Key Files
(none — this directory only contains subdirectories)

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [backend/](backend/AGENTS.md) | Spring Boot API Deployment/Service/RBAC (prod + dev variants) |
| [frontend/](frontend/AGENTS.md) | React/Vite static frontend Deployment/Service (prod + dev variants) |
| [nginx-ingress/](nginx-ingress/AGENTS.md) | Ingress resources routing `bee-guardians.com` / `dev.bee-guardians.com` to backend and frontend |

## For AI Agents

### Working In This Directory
- Every subdirectory follows a **prod / `-dev` pairing**: e.g. `backend/deployment.yaml` + `backend/deployment-dev.yaml`, each with its own Service and its own container image tag. Keep both in sync when changing shared config (env var names, ports, resource shape), but expect the image tag and CIDR allowlist values to differ between them.
- Images are pulled from the on-premise Harbor registry (`harbor.example.com:30443/guardians/...`) — image tags here are short git SHAs pinned per release, not `latest`.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>` per manifest, or `kubectl apply --dry-run=server` against a real cluster context for full validation (CRDs, RBAC, admission).
- Since ArgoCD auto-syncs with `selfHeal: true`, manual `kubectl apply` in a live cluster will be reverted — treat the cluster as read-only outside of this Git flow.

### Common Patterns
- `Deployment` + matching `Service` (type `ClusterIP`) per app; `revisionHistoryLimit: 3`; `imagePullPolicy: IfNotPresent`.
- Backend pods use a dedicated `spring-app-sa` ServiceAccount with a `Role`/`RoleBinding` granting it pod/service/ingress/networkpolicy management in `ns-wargame` (used to spin up per-user wargame environments at runtime).

## Dependencies

### Internal
- Synced by `../argocd-apps/backend.yaml`, `../argocd-apps/frontend.yaml`, `../argocd-apps/nginx-ingress.yaml`.
- Backend depends on `onpremise-cluster/postgresql`, `onpremise-cluster/vault` (via AppRole), and Redis (`redis-service.ns-db.svc.cluster.local`) which lives with the on-premise DB tier.

### External
- Harbor registry (`harbor.example.com:30443`) for container images.
- HashiCorp Vault AppRole auth (`VAULT_ROLE_ID`/`VAULT_SECRET_ID` secret `vault-approle`) for backend secret injection.
- AWS S3 (`s3-guardians-dev` bucket) for profile image storage.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
