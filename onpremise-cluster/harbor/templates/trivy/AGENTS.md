<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# trivy

## Purpose
Templates for the Trivy vulnerability scanner adapter, which Harbor Core calls to scan pushed images for CVEs. Active in this deployment (`../../values.yaml` sets `trivy.enabled: true`).

## Key Files

| File | Description |
| --- | --- |
| `trivy-sts.yaml` | `StatefulSet`: single container, scan-tuning env vars sourced from `../../values.yaml` (`vulnType`, `severity`, `ignoreUnfixed`, `skipUpdate`, `offlineScan`, `securityCheck`, `timeout`), Redis URL/job-queue URL/GitHub token pulled from `trivy-secret.yaml`, cache volume from PVC (`rook-ceph-fs`) |
| `trivy-secret.yaml` | `Secret`: `redisURL` (built via `harbor.redis.urlForTrivy`) and `gitHubToken` (empty by default in `../../values.yaml`) |
| `trivy-svc.yaml` | `Service`: single port |
| `trivy-tls.yaml` | Manual internal-TLS `Secret` (inactive — `internalTLS.enabled: false`) |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `trivy.gitHubToken` is empty in `../../values.yaml` — Trivy's vulnerability DB downloads from GitHub are subject to unauthenticated rate limits without it. If scans start failing with DB-download errors, setting a GitHub token here (via a proper Secret reference, not inline) is the likely fix — don't add the token as plaintext in `values.yaml` given the existing plaintext-secret issues elsewhere in this chart.
- `trivy.skipUpdate: false` and `trivy.offlineScan: false` (both in `../../values.yaml`) mean Trivy reaches out to the internet for DB updates and dependency identification on every scan — if this cluster's egress is restricted, scans will fail or hang until those are flipped.
- Cache/report data (`SCANNER_TRIVY_CACHE_DIR`, `_REPORTS_DIR`) persists via the same PVC pattern as other stateful components — losing it just means re-downloading the vulnerability DB, not losing scan history (which lives in Harbor's database).

### Testing Requirements
- `helm template ../../ -f ../../values.yaml -s templates/trivy/trivy-sts.yaml`.
- Verify scanning works end-to-end via Harbor's UI ("Scan" on a pushed image) rather than assuming a healthy pod means scanning works — DB download/network issues surface only at scan time.

### Common Patterns
- See `../AGENTS.md`. Runs as a `StatefulSet` (not Deployment) despite being logically stateless-per-scan, because of the persistent vulnerability-DB cache volume.

## Dependencies

### Internal
- Redis job queue via `harbor.redis.urlForTrivy` (→ `../redis`).
- Storage via `../../../rook-ceph` (`rook-ceph-fs`).
- Invoked by `../core` (`TRIVY_ADAPTER_URL`).

### External
- Image `goharbor/trivy-adapter-photon:v2.10.0`.
- GitHub (Trivy vulnerability DB source), unless `offlineScan`/`skipUpdate` are enabled.

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
