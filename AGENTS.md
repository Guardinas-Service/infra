<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# Guardians-Infra

## Purpose
GitOps repository for **BeeGuardians**, a hybrid-cloud Kubernetes infrastructure for a security-training platform. ArgoCD watches this repo and syncs its manifests to two clusters: a **cloud cluster** (AWS EC2-hosted, running the Spring Boot backend, React frontend, and nginx ingress) and an **on-premise cluster** (VM-hosted, running Harbor registry, Jenkins CI, Prometheus/Grafana monitoring, PostgreSQL, Redis, Vault, and Rook-Ceph storage). All infrastructure changes are made by editing YAML/Helm files here and letting ArgoCD apply them — there is no manual `kubectl apply` workflow in normal operation.

## Target Architecture — Cloud-Only Cost Optimization (DRAFT, not yet implemented)

**Status: planning only.** Nothing below has been applied yet. This is a project that was previously paused (not a live production system) and is now being solo-relaunched, so this section is the full migration plan as of 2026-07-24 — the manifests described in "Current architecture" above (Purpose section) are the old design being replaced, not something currently serving real traffic.

**Why**: the original hybrid design (on-prem VMs + cloud) existed to save money by offloading stateful/heavy services onto free/owned hardware. That hardware is gone, and re-creating it (e.g. on a spare laptop) reintroduces the same VPN/reliability/complexity cost without the "free hardware" upside — so the plan is cloud-only, but split across two very different workloads: a low-traffic stateless backend (doesn't need K8s at all) and a K8s-dependent wargame pod system (the one thing that genuinely needs a Kubernetes API for Fabric8 to create per-user pods dynamically).

### Remove
| Item | Why |
|---|---|
| `onpremise-cluster/` (all of it: Harbor, Jenkins, PostgreSQL, Rook-Ceph, Vault, on-prem monitoring) | The on-prem VM cluster it targets no longer exists |
| Nebula VPN (hybrid overlay network) | Only existed to bridge on-prem ↔ cloud; no longer needed once everything is single-cloud |
| Jenkins CI | Replaced by GitHub Actions (already proven in `Guardians-wargames/.github/workflows/deploy.yaml` — same pattern, extended to backend/frontend) |
| Harbor image registry (+ its Rook-Ceph-backed storage) | Replaced by Amazon ECR private repos (already used for wargame images) — includes built-in vulnerability scanning, no self-hosted storage needed |
| Vault | Replaced by AWS SSM Parameter Store (free, standard tier) — no unseal/HA burden, and no per-secret charge unlike Secrets Manager |
| Rook-Ceph | Only existed to turn raw VM disks into distributed storage; irrelevant once nothing is self-hosted on raw EC2 disks at that scale |
| Self-hosted PostgreSQL pod | Replaced by Supabase or Neon (managed Postgres, generous free tier) — see caveat below |
| `cloud-cluster/frontend/` (K8s Deployment/Service for the React app) | React/Vite build is static output — doesn't need a running container. Moves to Cloudflare Pages (static CDN hosting) |
| `cloud-cluster/backend/` (K8s Deployment/Service for Spring Boot) | Backend is a single stateless service with no need to live inside a K8s cluster — Fabric8 only needs *network access* to the wargame cluster's API, not co-location. Moves to AWS App Runner or ECS Fargate |
| `cloud-cluster/nginx-ingress/` | Only routed `/api` → backend and `/` → frontend; both leave K8s entirely, so this whole ingress (and its `force-ssl-redirect` annotation, which Cloudflare now handles) becomes dead |
| **ArgoCD** (`argocd-apps/`) | With backend/frontend off K8s, the only remaining K8s surface is the wargame (K3s) cluster, which changes rarely — a GitOps controller is more operational overhead than a `kubectl apply` step in the deploy workflow is worth at this scale |
| Prometheus/Grafana/Loki (self-hosted) | Replaced by AWS CloudWatch (App Runner/Fargate and K3s nodes emit to it natively, no extra infra to run) |
| EKS (if it was ever the plan) | Managed control plane has a flat ~$0.10/hr fee regardless of size — not worth it for a wargame-only cluster this small. Use **K3s** on plain EC2 instead (same K8s API, far lower resource/cost footprint) |

### Add
| Item | Role |
|---|---|
| **AWS App Runner or ECS Fargate** for `Guardians-backend` | Containerized Spring Boot, deployed via GitHub Actions (build → ECR → deploy). Keep **≥1 always-warm task** (~0.5 vCPU / 1GB) — a fully scale-to-zero JVM has a real cold-start penalty on first request |
| **Cloudflare Pages** for `Guardians-frontend` | Static hosting + CDN, deployed via GitHub Actions build step |
| **Cloudflare WAF + Load Balancing**, backend API only | Protects the Spring Boot API. **Must NOT be placed in front of wargame lab pod ingress** — the labs are intentionally exploitable (SQLi/XSS/RCE payloads), and a generic WAF ruleset would block the very attacks trainees are supposed to perform. Full custom WAF rules + the LB product are Cloudflare **paid-plan** features — the free plan's baseline proxy protection may be enough to start; treat the paid tier as optional, add only if actually needed |
| **K3s** (lightweight K8s) on plain EC2, provisioned via **Terraform** | Hosts only the wargame pods (Fabric8 target). Fixed size to start (1–2 nodes) — **no autoscaling (ASG) yet**; current traffic doesn't justify the added complexity (node draining, warm-pool tuning). Add ASG later if real usage demands it |
| EC2 **user-data** (cloud-init) bootstrap script, not Ansible | K3s agent join is a single `curl \| sh` command — user-data is the right-sized tool for ephemeral/rebuilt nodes; Ansible is overkill for a fleet this small and not persistent-config-managed |
| **Calico** as the K3s CNI (replacing default Flannel) | Flannel does **not** enforce `NetworkPolicy` — and `createNetworkPolicyForKaliPod` in `Guardians-backend` depends on policy enforcement actually working for per-user Kali-pod isolation. This must be swapped before relying on that isolation |
| K3s built-in **Traefik** as ingress controller | Replaces nginx-ingress. The dynamically-created wargame Ingress (`KubernetesPodAdapter.createWargamePod`) uses zero nginx-specific annotations, so this is a one-line change: `withIngressClassName("nginx")` → `withIngressClassName("traefik")` |
| Resource `requests`/`limits` on the wargame challenge pod (`createWargamePod`) | Currently **unset** in code (only the companion Kali pod has them: 500m/512Mi limit, 250m/256Mi request) — an unbounded pod is a scheduling/stability risk on small K3s nodes and must be fixed as part of this migration, not left as-is |
| Amazon ECR (private) | Image registry for backend |
| AWS SSM Parameter Store | App secrets (DB creds, JWT keys, mail creds) |
| Supabase **or** Neon (managed Postgres) | Primary database. **Caveat**: Supabase's free tier auto-pauses a project after 7 days with no requests, requiring a resume before it serves traffic again — risky if usage has long gaps (school breaks etc). Neon auto-resumes on the next query without manual intervention — prefer Neon if traffic is bursty/irregular; Supabase is fine if usage is steady |
| Upstash Redis (managed, pay-per-request) | Replaces the self-hosted Redis pod (session cache) |
| AWS CloudWatch | Metrics/logs for App Runner/Fargate + K3s nodes, zero extra infra. Grafana Cloud (managed, free-tier available) is a fallback if CloudWatch's dashboards feel insufficient later — not needed to start |

### Domains, dev access control & IaC coverage

**Domains** (matches the existing `도메인.com` / `dev.도메인.com` split already used in the old `ingress.yaml`/`ingress-dev.yaml`):
| Host | Points to | Access |
|---|---|---|
| `도메인.com` | Cloudflare Pages (prod frontend) | public |
| `api.도메인.com` | App Runner/Fargate (prod backend), Cloudflare-proxied | public |
| `dev.도메인.com` | Cloudflare Pages (dev frontend) | **IP-restricted** |
| `dev-api.도메인.com` | App Runner/Fargate (dev backend), Cloudflare-proxied | should get the **same IP restriction** for consistency — confirm this is wanted, since a public dev API would otherwise be an open backdoor even if the dev frontend is locked down |
| `{wargameId}-{userId}.wargames.도메인.com` | Per-user wargame pod (K3s, dynamic) | public (players must reach it) — **not** subject to the dev IP restriction, unrelated environment |

Since the previous setup routed frontend+backend on one host via `/` and `/api` path prefixes (now split across Cloudflare Pages + App Runner/Fargate), the frontend's API base URL config needs to point at `api.도메인.com` (or `dev-api.도메인.com`) instead of a relative `/api` path — flagged in the checklist below.

**Dev IP restriction**: implement via **Cloudflare Access (Zero Trust)** — create an Access application for `dev.도메인.com` (and `dev-api.도메인.com`) with an IP-range policy. Free tier covers this at this team size, it's fully Terraform-manageable via the Cloudflare provider, and it gives a proper deny page + access log (vs. a bare WAF custom rule, which also works but is less purpose-built for this). This only works if dev traffic is actually Cloudflare-proxied (orange-cloud DNS records) — also lock the AWS-side origin's Security Group to Cloudflare's published IP ranges only, so the restriction can't be bypassed by hitting the App Runner/Fargate URL directly instead of going through Cloudflare.

**Terraform coverage — everything, not just K3s**: all cloud resources should be Terraform-managed, not just the wargame EC2/K3s piece discussed earlier:
- **AWS provider**: App Runner/Fargate service + task definitions, ECR repos, SSM parameters, S3 bucket, VPC/networking + EC2 + Security Groups for K3s (Cloudflare-IP-only ingress where applicable)
- **Cloudflare provider**: DNS records for all the hosts above, Pages project config, Access application + IP policy for the dev hosts, WAF rules for the prod API
- **Neon or Supabase**: both have Terraform providers (Neon's is more mature) for provisioning the database itself
- **Upstash**: has an official Terraform provider for provisioning the Redis database
- Recommend **separate state per environment** (prod vs dev) — e.g. Terraform workspaces or separate state files/backends — so a dev-environment change can never accidentally reach into prod state.

### Keep as-is
- **Wargame pod-per-user model via Fabric8** — core product feature, unchanged; only what it targets (K3s instead of the old hybrid cluster) and how that cluster is provisioned changes.
- **Amazon S3** — unchanged (wargame zips, uploads).
- **`Guardians-wargames/.github/workflows/deploy.yaml`** — unchanged, already the pattern being extended to backend/frontend.

### New target architecture

```mermaid
graph TD
    subgraph Edge["Cloudflare"]
        CFP["Cloudflare Pages<br/>(Guardians-frontend, static)"]
        CFWAF["Cloudflare WAF + LB<br/>(backend API only — NOT wargame pods)"]
    end

    subgraph AWSManaged["AWS managed compute (no K8s)"]
        BE["Guardians-backend<br/>App Runner / Fargate<br/>(≥1 always-warm task)"]
    end

    subgraph K3sCluster["K3s on EC2 (Terraform, fixed size)"]
        WG["Wargame Pods<br/>(Fabric8-created per user)"]
        KALI["Kali attacker Pods<br/>(0.5 vCPU / 512Mi limit)"]
    end

    ECR[(Amazon ECR<br/>private + public)]
    SSM[(AWS SSM Parameter Store)]
    CW["AWS CloudWatch"]
    DB[(Supabase / Neon<br/>managed Postgres)]
    REDIS[(Upstash Redis)]
    S3B[(Amazon S3)]

    CFP -->|REST calls| CFWAF
    CFWAF --> BE
    BE --> DB
    BE --> REDIS
    BE --> S3B
    BE -->|Fabric8: create Pod/Service/Ingress| WG
    BE -->|Fabric8: create Pod| KALI
    WG -. image pull .-> ECR
    KALI -. image pull: kali .-> ECR
    BE -. secrets .-> SSM
    CW -.observes.-> BE
    CW -.observes.-> K3sCluster
```

```mermaid
graph LR
    DEV[Developer push] --> GH[GitHub repo]
    GH -- "Guardians-backend" --> GHA1["GitHub Actions:<br/>build → push ECR → deploy App Runner/Fargate"]
    GH -- "Guardians-frontend" --> GHA2["GitHub Actions:<br/>build → deploy Cloudflare Pages"]
    GH -- "Guardians-wargames (existing, unchanged)" --> GHA3[GitHub Actions]
    GHA3 --> ECR3[(Amazon ECR public)]
    GHA3 --> S3W[(S3 wargame_zips)]
    GH -- "Guardians-Infra (K3s config changes)" --> GHA4["GitHub Actions:<br/>terraform apply / kubectl apply<br/>(no ArgoCD)"]
    GHA4 --> K3S[K3s cluster]
```

### Migration checklist / open items
- [ ] Confirm CORS + cookie (`SameSite`/domain) settings on the backend still work once the frontend origin moves to a Cloudflare Pages domain instead of being served from the same cluster/ingress.
- [ ] Update `Guardians-frontend`'s API base URL config to point at `api.도메인.com`/`dev-api.도메인.com` instead of a relative `/api` path (the old same-host routing goes away once frontend/backend are on separate origins).
- [ ] Confirm whether `dev-api.도메인.com` should get the same Cloudflare Access IP restriction as `dev.도메인.com` (recommended — a public dev API would otherwise undermine the point of locking down the dev frontend).
- [ ] Lock the App Runner/Fargate origin's Security Group to Cloudflare's published IP ranges so the dev IP restriction can't be bypassed by hitting AWS directly.
- [ ] Decide Supabase vs Neon based on actual usage-gap pattern (steady vs bursty/seasonal).
- [ ] Scope the Cloudflare WAF rule set to exclude wargame pod hostnames/paths explicitly, and decide whether the paid WAF/LB tier is worth it yet vs. free-plan baseline protection.
- [x] Add resource `requests`/`limits` to `createWargamePod` in `KubernetesPodAdapter.java`. (Done 2026-07-24 in `d9b5bed`, carried through the 2026-07-29 pod-isolation rewrite in `9f8eb02` — this checklist just wasn't updated at the time. Matches the Kali pod's 500m/512Mi limit, 250m/256Mi request.)
- [x] Change `withIngressClassName("nginx")` → `"traefik"` in `KubernetesPodAdapter.java`. (Done 2026-07-29 — both wargame and Kali pod Ingresses now use `traefik`.)
- [x] `Guardians-backend`/`Guardians-frontend` GitHub Actions deploy workflows (build → ECR → App Runner; build → Cloudflare Pages). (Done 2026-07-24 in `d9b5bed` — see each repo's `.github/workflows/deploy.yml`. Frontend's `VITE_API_BASE_URL` is already wired per-branch to `api.도메인.com`/`dev-api.도메인.com`, so the earlier checklist item about updating the frontend's API base URL is also effectively done, modulo swapping in the real domain.)
- [x] `Guardians-Infra` GitHub Actions workflow for `terraform plan`/`apply`. (Added 2026-07-30, `.github/workflows/terraform.yml` — plan runs on any PR touching `terraform/**` for both envs; apply is per-environment, gated behind `terraform-dev`/`terraform-prod` GitHub Environments so a human has to approve before real cloud resources get created/changed. Those two Environments still need to be created under repo Settings, with reviewers assigned, before the gate does anything.)
- [ ] Set up K3s with Calico (not default Flannel) and verify `NetworkPolicy` actually isolates Kali pods post-migration (don't assume — test it).
- [ ] Remove `onpremise-cluster/`, `cloud-cluster/backend/`, `cloud-cluster/frontend/`, `cloud-cluster/nginx-ingress/`, and `argocd-apps/` only after the replacement (App Runner/Fargate, Cloudflare Pages, K3s+Terraform) is actually live — don't delete before the replacement works, to avoid a gap with nothing serving traffic.
- [ ] This AGENTS.md's "Purpose" section above and the workspace root `../AGENTS.md` diagrams still describe the **old** design — update both once the migration actually ships, not before.

### Rough cost estimate (monthly, low-traffic solo project)
Ballpark only — actual cost depends on region, exact instance/task sizing, and real usage; treat as a planning number, not a quote.

| Item | Est. monthly cost |
|---|---|
| Backend (Fargate, 1 always-warm 0.5 vCPU/1GB task) | ~$15–20 |
| K3s wargame cluster (1–2 small EC2, e.g. `t4g.small`, + EBS) | ~$15–30 |
| Amazon ECR (private, image storage) | ~$1–2 |
| SSM Parameter Store | $0 (standard tier is free) |
| Amazon S3 (zips/uploads) | ~$1–3 |
| AWS CloudWatch | ~$0–5 (mostly within free tier at this scale) |
| Route 53 (hosted zone + queries) | ~$1 |
| Supabase / Neon (Postgres) | $0 (free tier) |
| Upstash Redis | $0 (free tier at this request volume) |
| Cloudflare Pages | $0 (free tier) |
| Cloudflare WAF + LB (optional, paid tier) | $0 if skipped / ~$20–25 if added |
| **Total (without paid Cloudflare WAF/LB)** | **~$35–65/month** |
| **Total (with paid Cloudflare WAF/LB)** | **~$55–90/month** |

Biggest lever already pulled: **avoiding EKS's flat ~$0.10/hr (~$73/month) control-plane fee** by using K3s on plain EC2 instead — that alone is roughly the size of the entire rest of the bill. Second-biggest: using free-tier managed services (Supabase/Neon, Upstash, SSM, Cloudflare Pages) instead of self-hosting anything stateful.

## Key Files

| File | Description |
| --- | --- |
| `README.md` | Korean-language project overview: stack table, cluster layout, GitOps workflow, security/HA strategy, roadmap |

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [argocd-apps/](argocd-apps/AGENTS.md) | ArgoCD `Application`/Kustomization manifests that point ArgoCD at the other directories in this repo |
| [cloud-cluster/](cloud-cluster/AGENTS.md) | Manifests deployed to the AWS-hosted cloud cluster: backend, frontend, nginx-ingress |
| [onpremise-cluster/](onpremise-cluster/AGENTS.md) | Manifests deployed to the on-premise cluster: Harbor, Jenkins, monitoring, PostgreSQL, Rook-Ceph, Vault |

## For AI Agents

### Working In This Directory
- This is a **GitOps source of truth** — ArgoCD auto-syncs (`prune: true`, `selfHeal: true` on most Applications), so any manifest committed to the tracked branch (`dev` for most apps, `feat/monitoring` for the monitoring app) is applied to a live cluster. Treat edits as production changes, not drafts.
- Namespaces, node hostnames (e.g. `guardians3`–`guardians7`), and internal service DNS names (e.g. `postgres.ns-db.svc.cluster.local`) are real cluster topology — don't rename them without checking what depends on them.
- Several files in this tree contain plaintext credentials, tokens, or private keys committed directly to Git (see the harbor chart's `values.yaml`, the jobservice `secret.yaml`'s base64 dockerconfigjson, and various exporter Deployments). Never add new plaintext secrets; prefer Kubernetes `Secret` objects sourced from a vault/CI pipeline, and flag existing ones rather than propagating the pattern.

### Testing Requirements
- Validate YAML syntax before committing: `kubectl apply --dry-run=client -f <file>` (requires a kubeconfig, or use `--dry-run=client -f - < file` against any cluster with the right CRDs installed for ArgoCD/Rook-Ceph/Prometheus Operator resources).
- For the Harbor Helm chart under `onpremise-cluster/harbor/`, use `helm lint` and `helm template` (see that directory's AGENTS.md).
- For `kustomization.yaml`-driven directories (`argocd-apps/monitoring-app/`, `onpremise-cluster/monitoring/`, `onpremise-cluster/rook-ceph/`), validate with `kustomize build .` or `kubectl kustomize .`.
- There is no CI pipeline in this repo for infra validation — ArgoCD's own sync/health status after a merge is the practical test.

### Common Patterns
- Every ArgoCD `Application` manifest (`argocd-apps/*.yaml`) points `spec.source.path` at a directory in this repo and `spec.destination` at one of the two clusters; `syncPolicy.automated` with `prune`/`selfHeal` is the norm.
- Cloud-cluster workloads follow `deployment.yaml` + `service.yaml` (+ `-dev` variants for the dev environment) per app.
- On-premise workloads mix raw manifests (Jenkins, PostgreSQL, Vault, monitoring) with a full upstream-derived Helm chart (Harbor).

## Dependencies

### Internal
- `argocd-apps/` targets `cloud-cluster/` and `onpremise-cluster/` by relative path — keep directory renames in sync across both.

### External
- ArgoCD (GitOps controller, out-of-repo)
- Helm v3 (for the Harbor chart)
- Prometheus Operator CRDs (`ServiceMonitor`) — used throughout `onpremise-cluster/monitoring/`
- Rook-Ceph operator CRDs (`CephCluster`) — used in `onpremise-cluster/rook-ceph/`

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
