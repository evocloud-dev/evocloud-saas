# Papra

## Description

[Papra](https://papra.app/) is a minimalist, open-source, self-hosted document archiving and management platform designed for private individuals and organizations. Built as a single-writer Node.js application with embedded SQLite/libSQL database storage, a native persistent libSQL background task queue, optional envelope encryption for documents and local databases, S3-compatible object storage, protected loopback first-admin bootstrapping, External Secrets Operator integration, and Kubernetes Gateway API routing.

## Application Information
- **Version:** `26.8.0`
- **Official Website:** [https://papra.app/](https://papra.app/)
- **Upstream Project:** [https://github.com/papra-hq/papra](https://github.com/papra-hq/papra)
- **Container Base:**
  - Papra Application & Bootstrap InitContainer: [ghcr.io/papra-hq/papra](https://github.com/papra-hq/papra/pkgs/container/papra) (`ghcr.io/papra-hq/papra:26.8.0-rootless`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components

- **Application Workload (`papra`):** Single-writer (`replicas: 1`, `Recreate` strategy) Node.js Deployment serving HTTP on port `1221` with unprivileged execution (`runAsNonRoot: true`, `runAsUser: 1000`, `readOnlyRootFilesystem: true`), `RuntimeDefault` seccomp profile, all Linux capabilities dropped (`ALL`), and `/api/health` + `/api/ping` probes.
- **Bootstrap / Runtime InitContainer (`bootstrap` or `runtime-directories`):** When `bootstrap.enabled` is `true`, runs `bootstrap.mjs` to execute production database migrations (`pnpm migrate:up:prod`) and safely create and verify the initial administrator account on `127.0.0.1` before public exposure (never resetting existing accounts). When `bootstrap.enabled` is `false`, `runtime-directories` ensures `/app/app-data/db` exists before startup.
- **Immutable Bootstrap ConfigMap (`papra-bootstrap-<hash>`):** Timoni `timoniv1.#ImmutableConfig` (`immutable: true`) embedding `bootstrap.mjs` with a content-hash suffix so script updates automatically roll the Deployment.
- **Application Secrets (`papra-auth`, `papra-bootstrap`):** Kubernetes `Opaque` Secrets storing the session signing key (`AUTH_SECRET`) and initial administrator password, marked with `action.timoni.sh/one-off: "enabled"` when generated so existing cluster secrets are preserved across upgrades (automatically skipped when `auth.existingSecret` / `bootstrap.existingSecret` are set).
- **Workspace Storage (`papra` PVC):** PersistentVolumeClaim (`5Gi` default, mounted at `/app/app-data`) storing SQLite databases (`db.sqlite`, `tasks.sqlite`), configuration, and local documents, annotated with `action.timoni.sh/prune: "disabled"` when `persistence.retain` is `true`.
- **Service (`papra`):** Kubernetes Service (`ClusterIP` by default) exposing HTTP on port `1221` with optional dual-stack `ipFamilyPolicy` and `ipFamilies`.
- **ServiceAccount (`papra`):** Dedicated unprivileged Kubernetes ServiceAccount with `automountServiceAccountToken: false` enforced on the pod spec.
- **Gateway API HTTPRoute (`papra`):** Optional Gateway API v1 `HTTPRoute` resource(s) configured via `gatewayAPI.httpRoutes` with automatic default backend resolution to the Papra Service.
- **ExternalSecret (`papra-<item>`):** Optional External Secrets Operator v1 resource(s) for synchronizing auth, bootstrap, database, encryption, and S3 credentials from external secret stores without storing secrets in YAML.

## Prerequisites

- Kubernetes cluster v1.26+ (v1.30+ recommended)
- [Timoni CLI](https://timoni.sh) v0.17+ installed locally
- Optional: [Gateway API](https://gateway-api.sigs.k8s.io) CRDs and controller (e.g. Envoy Gateway) if `gatewayAPI.enabled` is active
- Optional: [External Secrets Operator](https://external-secrets.io) if `externalSecrets.enabled` is active
- Optional: S3-compatible object storage (`storage.driver: "s3"`) or remote libSQL endpoint (`database.remoteUrl`)

## Install

To create an instance using default values:

```shell
timoni -n default apply papra ./papra
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	server: {
		publicUrl: "https://documents.example.com"
	}
	auth: {
		existingSecret: "papra-auth"
	}
	bootstrap: {
		existingSecret: "papra-bootstrap"
	}
	gatewayAPI: {
		enabled: true
		httpRoutes: [
			{
				parentRefs: [
					{
						name:      "shared-gtw"
						namespace: "kube-system"
					},
				]
				hostnames: [
					"documents.example.com",
				]
			},
		]
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply papra ./papra \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all associated Kubernetes resources:

```shell
timoni -n default delete papra
```

> Note: When `persistence.retain` is `true` (default), the PersistentVolumeClaim is annotated with `action.timoni.sh/prune: "disabled"` so Timoni retains your workspace data on uninstall.

## Configuration

### General values

> All defaults are defined in [`values.cue`](./values.cue) and validated against [`templates/config.cue`](./templates/config.cue). For additional upstream Papra environment variables supported via `extraEnv` and `envFrom`, see the [Papra documentation](https://docs.papra.app/).

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `global` | `object` | `{}` | Global values accepted for Helm parent-chart compatibility |
| `nameOverride` | `string` | `""` | Override the chart/module name used in resource names |
| `fullnameOverride` | `string` | `""` | Override the complete generated resource name |
| `commonLabels` | `object` | `{}` | Common labels added to all resources |
| `commonAnnotations` | `object` | `{}` | Common annotations added to all resources |
| `replicaCount` | `int` | `1` | Single-writer replica count (strictly `1` with `Recreate` strategy) |
| `image.repository` | `string` | `"ghcr.io/papra-hq/papra"` | Papra container image repository |
| `image.tag` | `string` | `"26.8.0-rootless"` | Verified rootless image tag (mutable tags like `latest` are rejected) |
| `image.digest` | `string` | `""` | Optional immutable OCI manifest digest |
| `image.pullPolicy` | `string` | `"IfNotPresent"` | Kubernetes image pull policy |
| `imagePullSecrets` | `list` | `[]` | Registry credentials for a private mirror |
| `auth.secret` | `string` | `""` | Session signing secret (`AUTH_SECRET`); empty derives a deterministic one-off secret |
| `auth.existingSecret` | `string` | `""` | Existing Secret containing the session signing key (mutually exclusive with `auth.secret`) |
| `auth.secretKey` | `string` | `"auth-secret"` | Secret key holding the session signing key |
| `auth.allowRegistration` | `bool` | `false` | Allow native password signup for ordinary users (`AUTH_IS_REGISTRATION_ENABLED`) |
| `server.port` | `int` | `1221` | HTTP container port (`PORT`) |
| `server.publicUrl` | `string` | `"http://localhost:1221"` | Browser-facing origin used by native authentication (`APP_BASE_URL`) |
| `server.trustedCaSecret` | `string` | `""` | Existing Secret with a CA bundle extending Node trust (`NODE_EXTRA_CA_CERTS`) |
| `server.trustedCaKey` | `string` | `"ca.crt"` | Key inside `server.trustedCaSecret` containing the CA bundle |
| `extraEnv` | `list` | `[]` | Additional unmanaged environment variables (module-managed keys cannot be overridden) |
| `envFrom` | `list` | `[]` | Additional `envFrom` Secret/ConfigMap sources for bootstrap and app containers |
| `tasks.workerEnabled` | `bool` | `true` | Run native background worker (`PROCESS_MODE: "all"` vs `"web"`) |
| `tasks.pollIntervalMs` | `int` | `1000` | Local persistent libSQL queue polling interval in milliseconds |
| `database.remoteUrl` | `string` | `""` | Remote libSQL URL (`libsql://` or `https://`); empty uses local SQLite |
| `database.authTokenSecret` | `string` | `""` | Existing Secret containing remote libSQL authentication token (required with `remoteUrl`) |
| `database.authTokenKey` | `string` | `"auth-token"` | Secret key containing `DATABASE_AUTH_TOKEN` |
| `database.encryptionSecret` | `string` | `""` | Existing Secret containing local SQLite encryption key (incompatible with `remoteUrl`) |
| `database.encryptionKey` | `string` | `"database-encryption-key"` | Secret key containing `DATABASE_ENCRYPTION_KEY` |
| `storage.driver` | `string` | `"filesystem"` | Document storage driver: `filesystem` or `s3` |
| `storage.encryptionSecret` | `string` | `""` | Existing Secret containing native document envelope encryption key ring |
| `storage.encryptionKey` | `string` | `"document-encryption-keys"` | Secret key containing `DOCUMENT_STORAGE_DOCUMENT_KEY_ENCRYPTION_KEYS` |
| `storage.s3.forcePathStyle` | `bool` | `true` | Use path-style bucket addressing for S3-compatible endpoints |
| `storage.s3.endpoint` | `string` | `""` | S3 API endpoint (required when `storage.driver == "s3"`) |
| `storage.s3.region` | `string` | `""` | S3 region (required when `storage.driver == "s3"`) |
| `storage.s3.bucket` | `string` | `""` | Existing S3 bucket name (required when `storage.driver == "s3"`) |
| `storage.s3.existingSecret` | `string` | `""` | Existing Secret containing static S3 credentials (required when `storage.driver == "s3"`) |
| `storage.s3.accessKeyIdKey` | `string` | `"access-key-id"` | Secret key for S3 access key ID |
| `storage.s3.secretAccessKeyKey` | `string` | `"secret-access-key"` | Secret key for S3 secret access key |
| `serviceAccount.create` | `bool` | `true` | Create a dedicated ServiceAccount with no API permissions |
| `serviceAccount.name` | `string` | `""` | Existing or overridden ServiceAccount name |
| `serviceAccount.annotations` | `object` | `{}` | Additional ServiceAccount annotations |
| `serviceAccount.automountServiceAccountToken` | `bool` | `false` | Keep the Kubernetes API token unmounted inside pods |
| `service.type` | `string` | `"ClusterIP"` | Kubernetes Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `service.port` | `int` | `1221` | Service HTTP port |
| `service.annotations` | `object` | `{}` | Additional Service annotations |
| `service.ipFamilyPolicy` | `string` | `""` | Service IP family policy (`SingleStack`, `PreferDualStack`, `RequireDualStack`) |
| `service.ipFamilies` | `list` | `[]` | Requested IP address families (`IPv4`, `IPv6`) |
| `gatewayAPI.enabled` | `bool` | `false` | Render Gateway API `HTTPRoute` resources |
| `gatewayAPI.httpRoutes` | `list` | `[]` | `HTTPRoute` definitions (`name`, `labels`, `annotations`, `parentRefs`, `hostnames`, `rules`) |
| `externalSecrets.enabled` | `bool` | `false` | Render External Secrets Operator `ExternalSecret` resources |
| `externalSecrets.refreshInterval` | `string` | `"1h"` | Default refresh interval for external secrets |
| `externalSecrets.items` | `list` | `[]` | Native `ExternalSecret` definitions (`name`, `fullnameOverride`, `labels`, `annotations`, `spec`) |
| `probes.startup` | `object` | `{enabled: true, path: "/api/health", failureThreshold: 60, periodSeconds: 5, timeoutSeconds: 5}` | HTTP startup probe configuration |
| `probes.readiness` | `object` | `{enabled: true, path: "/api/health", failureThreshold: 3, periodSeconds: 10, timeoutSeconds: 5}` | HTTP readiness probe configuration |
| `probes.liveness` | `object` | `{enabled: true, path: "/api/ping", failureThreshold: 3, periodSeconds: 20, timeoutSeconds: 5}` | HTTP liveness probe configuration |
| `resources.requests.cpu` | `string` | `"250m"` | Compute CPU request for Papra |
| `resources.requests.memory` | `string` | `"512Mi"` | Compute memory request for Papra |
| `resources.limits.cpu` | `string` | `"1000m"` | Compute CPU limit for Papra |
| `resources.limits.memory` | `string` | `"1Gi"` | Compute memory limit for Papra |
| `podSecurityContext.runAsNonRoot` | `bool` | `true` | Enforce non-root execution |
| `podSecurityContext.runAsUser` | `int` | `1000` | Non-root UID for Papra container |
| `podSecurityContext.runAsGroup` | `int` | `1000` | Non-root GID for Papra container |
| `podSecurityContext.fsGroup` | `int` | `1000` | Filesystem group GID for mounted volumes |
| `podSecurityContext.fsGroupChangePolicy` | `string` | `"OnRootMismatch"` | Volume ownership change policy |
| `podSecurityContext.seccompProfile.type` | `string` | `"RuntimeDefault"` | Pod seccomp profile type |
| `securityContext.allowPrivilegeEscalation` | `bool` | `false` | Prevent privilege escalation |
| `securityContext.readOnlyRootFilesystem` | `bool` | `true` | Mount container root filesystem as read-only |
| `securityContext.capabilities.drop` | `list` | `["ALL"]` | Drop all Linux capabilities |
| `podLabels` | `object` | `{}` | Additional pod labels (cannot override selector labels) |
| `podAnnotations` | `object` | `{}` | Additional pod annotations |
| `nodeSelector` | `object` | `{}` | Node labels required for pod scheduling |
| `tolerations` | `list` | `[]` | Node taints tolerated by pods |
| `affinity` | `object` | `{}` | Pod scheduling affinity rules |
| `topologySpreadConstraints` | `list` | `[]` | Pod topology spread constraints |
| `priorityClassName` | `string` | `""` | Scheduling priority class name |
| `terminationGracePeriodSeconds` | `int` | `30` | Grace period for HTTP shutdown |
| `persistence.enabled` | `bool` | `true` | Persist `/app/app-data` via PVC |
| `persistence.existingClaim` | `string` | `""` | Pre-existing workspace PVC name |
| `persistence.storageClass` | `string` | `""` | StorageClass name (`""` cluster default, `"-"` disables dynamic provisioning) |
| `persistence.size` | `string` | `"5Gi"` | Requested workspace PVC storage capacity |
| `persistence.accessModes` | `list` | `["ReadWriteOnce"]` | PVC access mode (`ReadWriteOnce`, `ReadWriteOncePod`, `ReadWriteMany`) |
| `persistence.retain` | `bool` | `true` | Retain PVC on uninstall (`action.timoni.sh/prune: "disabled"`) |
| `persistence.annotations` | `object` | `{}` | Additional PVC annotations |
| `bootstrap.enabled` | `bool` | `true` | Run loopback first-admin bootstrap initContainer |
| `bootstrap.email` | `string` | `"admin@example.test"` | Initial administrator email (`BOOTSTRAP_EMAIL`) |
| `bootstrap.name` | `string` | `"Administrator"` | Initial administrator display name (`BOOTSTRAP_NAME`) |
| `bootstrap.password` | `string` | `""` | Initial administrator password; empty derives a deterministic one-off secret |
| `bootstrap.existingSecret` | `string` | `""` | Existing Secret containing the initial administrator password |
| `bootstrap.passwordKey` | `string` | `"password"` | Secret key containing the bootstrap password |
| `runtime.temporarySize` | `string` | `"1Gi"` | Size limit for `/tmp` emptyDir volume |
| `runtime.homeSize` | `string` | `"256Mi"` | Size limit for `/home/nonroot` emptyDir volume |

## Additional Resources

- **Official Website:** [https://papra.app/](https://papra.app/)
- **Documentation:** [https://docs.papra.app/](https://docs.papra.app/)
- **Upstream Source Code:** [https://github.com/papra-hq/papra](https://github.com/papra-hq/papra)
- **HelmForge Chart Docs:** [https://helmforge.dev/docs/charts/papra](https://helmforge.dev/docs/charts/papra)
- **Timoni Documentation:** [https://timoni.sh/](https://timoni.sh/)

## Changelog

### 0.1.1 - 2026-12-31
- Updated Papra image from `26.7.1-rootless` to `26.8.0-rootless`.

## Kubesec Scan Scores

| Resource | Score | Critical Findings | Advice |
| :--- | :--- | :--- | :--- |
| `Deployment/papra.default` | 12 | None | Passed restricted pod security profile (`runAsNonRoot: true`, `runAsUser: 1000`, `readOnlyRootFilesystem: true`, `allowPrivilegeEscalation: false`, `RuntimeDefault` seccomp, `drop: ["ALL"]`) |
