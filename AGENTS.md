<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# Guardians-Infra

## Purpose
Infrastructure-as-code repository for **BeeGuardians**, a security-training platform, currently mid-migration to a cloud-only architecture. The old hybrid GitOps design (ArgoCD syncing an on-prem VM cluster running Harbor/Jenkins/Vault/Rook-Ceph plus an AWS cloud cluster running the backend/frontend/nginx-ingress) was **removed from this repo on 2026-07-30** — the on-prem hardware it targeted no longer exists, it was confirmed to be carrying zero live traffic at removal time, and nothing here currently applies to a running cluster. `terraform/` (see "Target Architecture" below) is the only infrastructure this repo describes going forward.

## Target Architecture — Cloud-Only Cost Optimization (DRAFT, not yet implemented)

**Status: planning only.** Nothing below has been applied yet — no Terraform `apply` has ever been run (no `.tfstate`), no AWS account resources exist, no domain has been purchased. This is a project that was previously paused (not a live production system) and is now being solo-relaunched, so this section is the full migration plan as of 2026-07-24.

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
- [x] Remove `onpremise-cluster/`, `cloud-cluster/backend/`, `cloud-cluster/frontend/`, `cloud-cluster/nginx-ingress/`, and `argocd-apps/`. (Done 2026-07-30 — user explicitly confirmed the old on-prem/ArgoCD-managed infra was already carrying zero live traffic, so this didn't need to wait for the new infra to go live first. `Guardians-backend`/`Guardians-frontend`'s `Jenkinsfile`s were removed in the same pass, superseded by each repo's `.github/workflows/deploy.yml`.)
- [x] This AGENTS.md's "Purpose" section above and the workspace root `../AGENTS.md` diagrams described the **old** design — this file's Purpose section was updated 2026-07-30 alongside the directory removal; the workspace root `../AGENTS.md` diagrams (CI/CD & GitOps pipeline, system architecture) still need the same treatment.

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
| [terraform/](terraform/README.md) | Cloud-only infra IaC (draft, not yet applied) — `k3s-cluster`, `backend-service`, `data-stores`, `dns`, `dev-access` modules; see "Target Architecture" above |
| [.github/workflows/](.github/workflows/terraform.yml) | `terraform plan`/`apply` CI, gated per-environment behind GitHub Environments |

`argocd-apps/`, `cloud-cluster/`, and `onpremise-cluster/` (the old hybrid ArgoCD/on-prem design) were removed 2026-07-30 — see git history before that date if you need to reference the old manifests.

## For AI Agents

### Working In This Directory
- This repo no longer has a live GitOps target — there is no ArgoCD, no on-prem cluster, no AWS cloud cluster serving traffic today. `terraform/` is a draft skeleton (see "What you MUST fill in" in `terraform/README.md`); nothing here is currently applied anywhere.
- Namespaces and internal service DNS names referenced inside `terraform/modules/k3s-cluster/` describe the *future* wargame-only K3s cluster, not any currently-running infrastructure.

### Testing Requirements
- For `terraform/`: `terraform fmt -check -recursive` and `terraform validate` (see `terraform/README.md` and `.github/workflows/terraform.yml` for the full CI flow, including per-environment `plan`).
- There is no other infra content in this repo to validate.

### Common Patterns
- Terraform modules follow the standard `main.tf`/`variables.tf`/`outputs.tf`/`versions.tf` layout; `envs/{prod,dev}/` hold per-environment `.tfvars` + backend config, keeping state isolated.

## Dependencies

### Internal
None — `terraform/` modules are wired together via `terraform/main.tf`, not cross-directory references.

### External
- Terraform >= 1.6.0; providers: `hashicorp/aws`, `cloudflare/cloudflare` (v4), `kislerdm/neon`, `upstash/upstash`, `hashicorp/random` (see `terraform/providers.tf`).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
