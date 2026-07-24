<!-- Parent: ../AGENTS.md -->
<!-- Generated: 2026-07-23 | Updated: 2026-07-23 -->

# jenkins

## Purpose
Jenkins CI server running as a single-replica StatefulSet on the on-premise cluster, with persistent storage for `/var/jenkins_home` and a Docker-registry pull secret for authenticating to Harbor.

## Key Files

| File | Description |
| --- | --- |
| `statefulset.yaml` | `StatefulSet` `jenkins` (namespace `ns-devops`), image `jenkins/jenkins:lts`, pinned via `nodeAffinity` to host `guardians7`, ports 8080 (UI) + 50000 (agent), `JAVA_OPTS=-Xmx1g -Xms512m`, mounts `jenkins-refresh` PVC at `/var/jenkins_home` |
| `pvc.yaml` | `PersistentVolumeClaim` `jenkins-refresh` (namespace `ns-devops`), `ReadWriteMany`, 5Gi, `storageClassName: rook-ceph-fs` |
| `secret.yaml` | `Secret` `harbor-secret` (namespace `ns-devops`), type `kubernetes.io/dockerconfigjson` — base64-encoded Harbor robot-account credentials for `harbor.example.com:30443` |

## Subdirectories
(none)

## For AI Agents

### Working In This Directory
- `secret.yaml` contains a **base64-encoded `.dockerconfigjson` with a live Harbor robot-account password embedded**. Base64 is encoding, not encryption — treat this file as a plaintext credential. Never add new secrets this way; use `existingSecret` references or a sealed-secrets/Vault-backed approach, and avoid printing/decoding this value in logs or chat.
- `nodeAffinity: In [guardians7]` pins Jenkins to one specific physical/VM node — if that node is drained or renamed, Jenkins won't reschedule elsewhere. Coordinate with whoever manages node inventory before changing this.
- Long liveness/readiness `initialDelaySeconds: 600` reflects Jenkins' slow cold-start; don't shorten this without confirming Jenkins actually boots faster in practice, or pods will be killed mid-startup.

### Testing Requirements
- `kubectl apply --dry-run=client -f <file>` per manifest.
- After deploying, confirm the PVC binds (`kubectl get pvc jenkins-refresh -n ns-devops`) and the pod schedules on `guardians7` (`kubectl get pod -o wide -n ns-devops`).

### Common Patterns
- `securityContext.runAsUser/fsGroup: 1000` matches the Jenkins image's default `jenkins` user.

## Dependencies

### Internal
- Storage backed by `../rook-ceph` (`rook-ceph-fs` StorageClass).
- Pulls images from `../harbor` via the `harbor-secret` credential.

### External
- `jenkins/jenkins:lts` image (Docker Hub / Jenkins project).

<!-- MANUAL: Any manually added notes below this line are preserved on regeneration -->
