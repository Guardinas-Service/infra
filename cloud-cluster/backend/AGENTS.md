<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# backend

## Purpose
Kubernetes manifests for the Spring Boot backend API running on the cloud cluster, in both production and dev variants, plus the RBAC objects that let the backend dynamically manage per-user "wargame" environments in the `ns-wargame` namespace.

## Key Files

| File | Description |
| --- | --- |
| `deployment.yaml` | Prod `Deployment` `backend` (namespace `ns-app`, 2 replicas), image `harbor.example.com:30443/guardians/backend:ebfff08`; wires DB/Redis/Vault/mail/S3/health-check env vars |
| `deployment-dev.yaml` | Dev `Deployment` `backend-dev`, image tag `2436c2a`, same env wiring plus Prometheus scrape annotations (`prometheus.io/scrape`, `/path`, `/port`) |
| `service.yaml` | `Service` `backend` (ClusterIP, port 80 → 8080) |
| `service-dev.yaml` | `Service` `backend-dev` (ClusterIP, port 80 → 8080) |
| `serviceaccount.yaml` | `ServiceAccount` `spring-app-sa` used by both backend Deployments |
| `role.yaml` | `Role` `wargame-manager` in `ns-wargame`: get/list/watch/create/delete on pods, services, ingresses, networkpolicies |
| `rolebinding.yaml` | `RoleBinding` `allow-spring-to-manage-wargame`: binds `spring-app-sa` (from `ns-app`) to the `wargame-manager` Role in `ns-wargame` |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `deployment.yaml` and `deployment-dev.yaml` must be kept structurally in sync (same env var names/order) except for: image tag, resource name suffix (`-dev`), the `ALB_CIDR_2` value, and the dev-only Prometheus annotations. When adding an env var to one, add it to the other unless it's deliberately environment-specific.
- The Vault secrets (`VAULT_ROLE_ID`, `VAULT_SECRET_ID`) are pulled from a `vault-approle` Secret that must already exist in `ns-app` — this directory does not create it; it's provisioned via Vault/CI outside this repo.
- `role.yaml` + `rolebinding.yaml` grant the backend real cluster-admin-adjacent power over `ns-wargame` (create/delete pods, services, ingresses, networkpolicies) — this is intentional (dynamic wargame provisioning) but any change here directly changes what the backend pod can do to the cluster.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>` for each manifest, or `--dry-run=server` for RBAC validation against a real cluster.
- After changing `role.yaml`, verify with `kubectl auth can-i --as=system:serviceaccount:ns-app:spring-app-sa <verb> <resource> -n ns-wargame`.

### Common Patterns
- `revisionHistoryLimit: 3`, `imagePullPolicy: IfNotPresent`, `serviceAccountName: spring-app-sa` on both Deployments.
- Backend health-check URLs point at on-premise services (`onpremise-server:30101/30443/30601/30501`) — these are NodePort endpoints on the on-prem cluster host, used by the app's own status dashboard.

## Dependencies

### Internal
- Deployed by `../../argocd-apps/backend.yaml`.
- Depends on `../../onpremise-cluster/postgresql` (via `DB_HOST=postgres.ns-db.svc.cluster.local`), `../../onpremise-cluster/vault` (AppRole), and a Redis instance at `redis-service.ns-db.svc.cluster.local`.

### External
- Harbor registry image `guardians/backend`.
- AWS S3 bucket `s3-guardians-dev`, region `ap-northeast-2`.
- Gmail SMTP (`smtp.gmail.com:587`) for outbound mail.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
