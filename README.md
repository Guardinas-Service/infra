# Guardians-Infra: 클라우드 온리 인프라 구성 (마이그레이션 진행 중)

## 🔧 프로젝트 개요

**Guardians-Infra**는 보안 훈련 플랫폼 **Guardians**의 인프라 저장소입니다. 기존에는 온프레미스 VM 클러스터와 AWS 클라우드 클러스터를 ArgoCD로 함께 관리하는 **하이브리드 Kubernetes 인프라**였으나, 온프레미스 하드웨어가 사라지면서 **클라우드 온리(cloud-only) 구조로 재설계 중**입니다.

> ⚠️ **현재 상태**: 이 문서는 재설계 후의 목표 아키텍처를 설명합니다. 실제 적용 여부와 세부 체크리스트는 [`AGENTS.md`의 "Target Architecture" 섹션](AGENTS.md)을 참고하세요. `terraform/`은 아직 첫 draft skeleton 단계이며 적용되지 않은 리소스가 있을 수 있습니다.

---

## 🧱 왜 클라우드 온리인가

기존 하이브리드 설계는 상태를 가지는 무거운 서비스(레지스트리, DB, 스토리지 등)를 무료/보유 하드웨어에 올려 비용을 절감하기 위한 구조였습니다. 그 온프레미스 하드웨어가 더 이상 존재하지 않기 때문에, 이를 다시 구축하는 것은 VPN/신뢰성/운영 복잡도 비용만 재도입하고 "무료 하드웨어"라는 이점은 없습니다. 그래서 워크로드를 두 종류로 나눠 전부 클라우드로 옮깁니다.

- **트래픽이 적은 무상태 백엔드** → K8s 자체가 필요 없음
- **워게임 Pod 시스템** → Fabric8이 동적으로 Pod를 생성해야 하므로 유일하게 Kubernetes API가 필요한 부분

---

## 📦 목표 스택

| 컴포넌트                          | 역할                                                    |
| ---------------------------------- | ------------------------------------------------------- |
| **Spring Boot** (App Runner/Fargate) | 백엔드 서비스 — K8s 밖, 상시 워밍 태스크 1개 이상 유지 |
| **React (Vite)** (Cloudflare Pages) | 프론트엔드 정적 호스팅 + CDN                            |
| **K3s on EC2** (Terraform)         | 워게임 Pod 전용 경량 K8s 클러스터 (고정 크기, 오토스케일링 없음) |
| **Calico**                         | K3s CNI — Kali Pod ↔ 워게임 Pod 간 `NetworkPolicy` 격리 강제 |
| **Traefik** (K3s 내장)             | 워게임 Ingress 컨트롤러 (기존 nginx-ingress 대체)        |
| **Amazon ECR**                     | 이미지 레지스트리 (프라이빗+퍼블릭) — Harbor 대체        |
| **AWS SSM Parameter Store**        | 앱 시크릿 관리 — Vault 대체                              |
| **Supabase / Neon**                | 관리형 PostgreSQL — 자체 호스팅 PostgreSQL 대체         |
| **Upstash Redis**                  | 관리형 Redis (요청당 과금) — 자체 호스팅 Redis 대체     |
| **Amazon S3**                      | 워게임 zip/업로드 저장 (기존 유지)                       |
| **AWS CloudWatch**                 | 메트릭/로그 — Prometheus/Grafana/Loki 자체 호스팅 대체  |
| **Cloudflare WAF + LB**            | 백엔드 API 보호 전용 (워게임 Pod 인그레스에는 절대 적용 안 함) |

Harbor, Jenkins, Vault, Rook-Ceph, 온프레미스 모니터링, ArgoCD, nginx-ingress는 목표 아키텍처에서 제거됩니다. 사유는 [`AGENTS.md`의 Remove 표](AGENTS.md)를 참고하세요.

---

## 🧭 목표 아키텍처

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

배포는 GitHub Actions 기반이며, ArgoCD는 사용하지 않습니다 (백엔드/프론트엔드가 K8s 밖으로 나가면서 남는 K8s 표면이 K3s 워게임 클러스터뿐이라 GitOps 컨트롤러를 유지할 만큼의 이점이 없음).

---

## 🧭 저장소 구조

```
Guardians-Infra/
├── terraform/            # 클라우드 온리 인프라 IaC (draft skeleton)
│   ├── envs/{dev,prod}/  # 환경별 state 분리
│   └── modules/          # backend-service, data-stores, dev-access, dns, k3s-cluster
├── argocd-apps/          # (레거시) ArgoCD Application 매니페스트 — 제거 예정
├── cloud-cluster/        # (레거시) 클라우드 K8s 클러스터 매니페스트 — 제거 예정
└── onpremise-cluster/    # (레거시) 온프레미스 K8s 클러스터 매니페스트 — 제거 예정
```

`argocd-apps/`, `cloud-cluster/`, `onpremise-cluster/`는 대체(App Runner/Fargate, Cloudflare Pages, K3s+Terraform)가 실제로 라이브가 된 이후에만 제거합니다 — 트래픽을 받는 것이 아무것도 없는 공백 구간을 만들지 않기 위함입니다.

---

## 🌐 도메인 & 접근 제어

| 호스트                                     | 대상                                    | 접근             |
| ------------------------------------------ | --------------------------------------- | ---------------- |
| `도메인.com`                               | Cloudflare Pages (prod frontend)        | public           |
| `api.도메인.com`                           | App Runner/Fargate (prod backend)       | public           |
| `dev.도메인.com`                           | Cloudflare Pages (dev frontend)         | IP 제한          |
| `dev-api.도메인.com`                       | App Runner/Fargate (dev backend)        | IP 제한 (dev와 동일) |
| `{wargameId}-{userId}.wargames.도메인.com` | 유저별 워게임 Pod (K3s, 동적 생성)      | public           |

Dev IP 제한은 **Cloudflare Access (Zero Trust)**로 구현하고, AWS 측 오리진 Security Group도 Cloudflare IP 대역으로만 열어 우회를 막습니다.

---

## 💰 예상 비용 (월, 저트래픽 기준)

| 항목                                              | 예상 비용        |
| -------------------------------------------------- | ----------------- |
| 합계 (Cloudflare WAF/LB 유료 옵션 제외)            | **~$35–65/month** |
| 합계 (Cloudflare WAF/LB 유료 옵션 포함)            | **~$55–90/month** |

세부 내역은 [`AGENTS.md`](AGENTS.md#rough-cost-estimate-monthly-low-traffic-solo-project)를 참고하세요. EKS 대신 **K3s on plain EC2**를 선택한 것이 가장 큰 비용 절감 요소입니다 (EKS 컨트롤 플레인 고정비 ~$73/월 회피).

---

## 📘 마이그레이션 체크리스트

전체 체크리스트와 오픈 아이템은 [`AGENTS.md`](AGENTS.md#migration-checklist--open-items)에서 관리합니다. 주요 항목:

- [ ] CORS/쿠키 설정 — 프론트엔드가 Cloudflare Pages 별도 origin으로 이동
- [ ] 프론트엔드 API base URL을 `api.도메인.com`으로 변경
- [ ] `KubernetesPodAdapter.createWargamePod`에 resource `requests`/`limits` 추가
- [x] `withIngressClassName("nginx")` → `"traefik"` 변경 (완료 2026-07-29)
- [ ] K3s에 Calico 설치 후 `NetworkPolicy` 격리 실제 검증
- [ ] 레거시 디렉터리(`onpremise-cluster/`, `cloud-cluster/`, `argocd-apps/`)는 대체 인프라가 라이브된 뒤에만 제거

---

> 이 저장소는 `Guardians` 팀의 클라우드 온리 보안 훈련 플랫폼 인프라를 Terraform 기반 IaC로 관리합니다. 마이그레이션 이전의 하이브리드(Harbor/Jenkins/Vault/Rook-Ceph 포함) 설계에 대한 참고가 필요하면 Git 히스토리(`6c6b789` 이전) 또는 `AGENTS.md`의 "Purpose" 섹션을 확인하세요.
