<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# templates

## Purpose
Helm chart templates that render every Kubernetes resource for the Harbor deployment: per-component Deployments/StatefulSets/Services/ConfigMaps/Secrets, the Ingress, internal/external TLS material, and shared helper functions. This is the upstream `goharbor/harbor-helm` template tree, driven by `../values.yaml`.

## Key Files

| File | Description |
| --- | --- |
| `_helpers.tpl` | Shared named templates: name/label helpers (`harbor.name`, `harbor.labels`, `harbor.matchLabels`), per-component resource-name helpers (`harbor.core`, `harbor.registry`, etc.), port helpers that switch on `internalTLS.enabled`, Redis URL builders for each consumer (core/jobservice/registry/trivy/cache), database/Redis credential resolution (including reading existing Secrets via `lookup`), and tracing env-var helpers |
| `harbor-tls-secret.yaml` | Creates the ingress TLS `Secret` from `expose.tls.secret.cert`/`key` when `expose.tls.certSource: secret` |
| `NOTES.txt` | Post-install/upgrade message Helm prints, pointing the user at `externalURL` |

## Subdirectories

| Directory | Purpose |
| --- | --- |
| [core/](core/AGENTS.md) | Harbor Core API server: Deployment, ConfigMap (`app.conf` + env), Secret (tokens/keys), Service, manual-TLS Secret, and a pre-upgrade DB migration Job |
| [database/](database/AGENTS.md) | Internal PostgreSQL StatefulSet/Secret/Service — **inactive** in this deployment since `database.type: external` is set in `../values.yaml` |
| [exporter/](exporter/AGENTS.md) | Prometheus metrics exporter for Harbor: Deployment, ConfigMap, Secret, Service |
| [ingress/](ingress/AGENTS.md) | `Ingress` resource routing to core/portal, plus an auto-generated TLS Secret |
| [internal/](internal/AGENTS.md) | Single template generating the shared internal-mTLS CA and per-component cert Secrets (core, jobservice, registry, portal, trivy) |
| [jobservice/](jobservice/AGENTS.md) | Async job runner: Deployment, ConfigMap (`config.yml` + env), PVC for job logs, Secret, Service, manual-TLS Secret |
| [metrics/](metrics/AGENTS.md) | Chart-wide `ServiceMonitor` covering all components' metrics endpoints |
| [nginx/](nginx/AGENTS.md) | Reverse-proxy nginx used only when `expose.type != ingress`; Deployment, HTTP/HTTPS ConfigMaps, auto-TLS Secret, Service — **inactive** here since `expose.type: ingress` |
| [portal/](portal/AGENTS.md) | Web UI: Deployment, ConfigMap (nginx.conf serving the static UI), Service, manual-TLS Secret |
| [redis/](redis/AGENTS.md) | Internal Redis StatefulSet/Service — **active** in this deployment (`redis.type: internal`) |
| [registry/](registry/AGENTS.md) | Docker Registry + registryctl sidecar: Deployment, ConfigMap (registry + ctl config), Secret(s), PVC, Service, manual-TLS Secret |
| [trivy/](trivy/AGENTS.md) | Vulnerability scanner: StatefulSet, Secret (Redis URL + GitHub token), Service, manual-TLS Secret |

## For AI Agents

### Working In This Directory
- Nearly every template is gated by `{{- if <condition> }}` blocks tied to `../values.yaml` — e.g. `database/` templates only render `{{- if eq .Values.database.type "internal" -}}` (false here), `nginx/` templates only render `{{- if ne .Values.expose.type "ingress" }}` (false here), and TLS Secret templates (`*-tls.yaml` in most component dirs) only render `{{- if eq .Values.internalTLS.certSource "manual" }}`. **Reading a template file does not tell you whether it's active** — always cross-check against `../values.yaml`.
- `checksum/*` annotations (e.g. `checksum/configmap`, `checksum/secret`, `checksum/tls`) computed via `sha256sum` of another template's rendered output are set on Pod templates specifically so that changing a ConfigMap/Secret triggers a rolling restart of the Deployment that consumes it — this is how Harbor picks up config changes without a manual rollout restart. Preserve this pattern if adding new config-driven components.
- Secrets use a `lookup` + fallback chain (see `_helpers.tpl`'s `harbor.secretKeyHelper`) so that `helm upgrade` reuses previously-generated random secrets instead of rotating them every time — don't replace `lookup`-based defaults with plain `randAlphaNum` unless you intend every upgrade to rotate that secret (which would break existing sessions/tokens).
- All resource names are built via `harbor.<component>` helpers in `_helpers.tpl` (e.g. `harbor.core`, `harbor.registry`) which prefix with the Helm release name — never hardcode a resource name in a new template; use `{{ template "harbor.<component>" . }}`.

### Testing Requirements
- `helm template ../  -f ../values.yaml` (or `helm template .. -f ../values.yaml` from `harbor/`) to render the full tree and inspect exactly which conditional branches are active for this deployment.
- `helm lint ..` from the chart root.
- When editing a template, re-render and diff against the previous output (`helm template ... > /tmp/before.yaml` before, `> /tmp/after.yaml` after) to catch unintended changes in unrelated resources caused by shared helpers.

### Common Patterns
- Component directory shape: `<name>-dpl.yaml`/`-ss.yaml` (Deployment/StatefulSet), `-cm.yaml`/`-cm-env.yaml` (ConfigMap), `-secret.yaml` (Secret), `-svc.yaml` (Service), `-tls.yaml` (manual internal-TLS Secret).
- `securityContext: runAsUser: 10000, fsGroup: 10000` on most app components; `999` for database/redis (matching the postgres/redis image's default UID).
- `automountServiceAccountToken: {{ .Values.<component>.automountServiceAccountToken | default false }}` — service account tokens are not mounted by default per-component.

## Dependencies

### Internal
- All templates read from `../values.yaml` via `.Values.*` and rely on `_helpers.tpl`'s named templates.

### External
- Kubernetes API versions: `apps/v1`, `v1`, `networking.k8s.io/v1` (or `v1beta1`/`extensions/v1beta1` depending on `expose.ingress.kubeVersionOverride`), `batch/v1`, `monitoring.coreos.com/v1` (for `metrics/metrics-svcmon.yaml`).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
