# OpnForm

## Description
[OpnForm](https://opnform.com/) is an open-source, no-code form builder that lets you create, customize, and share forms in minutes without writing code. Built with a Laravel PHP-FPM API, a Nuxt 4 SSR frontend, background queue workers, and a cron scheduler, it supports file uploads, conditional logic, email notifications, webhooks, and third-party integrations.


## Application Information
- **Version:** 2.10.0
- **Upstream Project:** [https://github.com/JhumanJ/OpnForm](https://github.com/JhumanJ/OpnForm)
- **Container Base:**
  - OpnForm API / Worker / Scheduler: [docker.io/jhumanj/opnform-api](https://hub.docker.com/r/jhumanj/opnform-api) (`jhumanj/opnform-api:2.10.0`)
  - OpnForm UI (Nuxt 4): [docker.io/jhumanj/opnform-client](https://hub.docker.com/r/jhumanj/opnform-client) (`jhumanj/opnform-client:2.10.0`)
  - Standalone Reverse Proxy (NGINX): [docker.io/library/nginx](https://hub.docker.com/_/nginx) (`nginx:1.31.11-alpine`)
  - PostgreSQL Database: [docker.io/library/postgres](https://hub.docker.com/_/postgres) (`postgres:19.0-trixie`)
  - Valkey / Redis Cache & Queue: [docker.io/valkey/valkey](https://hub.docker.com/r/valkey/valkey) (`valkey:9.2`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **OpnForm API (`apiDeploy`, `apiSvc`):** Laravel PHP-FPM backend running `jhumanj/opnform-api:2.10.0` on FastCGI port `9000`, with init containers verifying PostgreSQL and Redis reachability prior to startup.
- **OpnForm UI (`uiDeploy`, `uiSvc`):** Nuxt 4 SSR frontend running `jhumanj/opnform-client:2.10.0` as non-root (`65510:65510`) on port `3000`.
- **Standalone NGINX Proxy (`nginxDeploy`, `nginxSvc`):** Dedicated `nginx:1.31.11-alpine` Deployment and ClusterIP Service on port `80` translating HTTP traffic to the UI (`:3000`) and API FastCGI (`:9000`), with `/nginx-health` probes.
- **Queue Worker (`workerDeploy`):** Asynchronous Laravel queue processor (`php artisan queue:work`) with `60s` graceful termination for emails, exports, and webhooks.
- **Scheduler (`schedulerDeploy`):** Strictly single-replica Laravel cron runner (`php artisan schedule:work`) with `app:scheduler-status` health checks.
- **Database Migration Job (`migrateJob`):** One-shot Kubernetes Job executing `php artisan migrate --force --isolated=75 --no-interaction`.
- **Application Config & Secret (`cmEnv`, `cmNginx`, `secret`):** ConfigMaps for runtime environment variables and NGINX routing rules, plus a Kubernetes Secret storing `APP_KEY`, `JWT_SECRET`, `FRONT_API_SECRET`, `NUXT_API_SECRET`, and datastore credentials (skipped when `opnform.existingSecret` is set).
- **Local Storage PVC (`storagePVC`):** Shared PersistentVolumeClaim (`10Gi`) mounted at `/usr/share/nginx/html/storage` across `api`, `worker`, and `scheduler` when `objectStorage.provider` is `"local"`.
- **PostgreSQL StatefulSet (`dbStatefulSet`, `dbSvc`, `dbHeadlessSvc`):** Dedicated PostgreSQL 19 StatefulSet (`postgres:19.0-trixie`) running non-root (`999:999`) with persistent volume storage (`8Gi`), ClusterIP service, and headless service.
- **Redis / Valkey StatefulSet (`redisStatefulSet`, `redisSvc`, `redisHeadlessSvc`):** Dedicated Valkey 9.2 StatefulSet (`valkey:9.2`) running non-root (`999:999`) for cache, sessions, and queues with persistent volume storage (`1Gi`).
- **Gateway API HTTPRoute (`httpRoute`):** Optional Gateway API `v1` `HTTPRoute` routing traffic from your cluster Gateway (e.g. Envoy Gateway) to `nginx` (or custom `ui`/`nginx` rules).
- **Autoscaling & Availability (`apiHPA`, `uiHPA`, `nginxHPA`, `apiPDB`, `uiPDB`, `nginxPDB`):** Optional `HorizontalPodAutoscaler` (`autoscaling/v2`) and `PodDisruptionBudget` (`policy/v1`) resources for `api`, `ui`, and `nginx`.
- **ExternalSecret (`externalsecret_*`):** Optional External Secrets Operator `v1` resources synchronizing credentials from external secret stores.
- **ServiceAccount (`sa`):** Dedicated Kubernetes ServiceAccount with `automountServiceAccountToken: false`.

## Prerequisites
- Kubernetes cluster v1.20+ (recommended v1.30+)
- [Timoni CLI](https://timoni.sh) v0.17+ installed locally
- Optional: [Gateway API](https://gateway-api.sigs.k8s.io) CRDs and controller (e.g. Envoy Gateway) if `gatewayAPI.enabled` is `true`
- Optional: [External Secrets Operator](https://external-secrets.io) if `externalSecrets.enabled` is `true`

## Install

To create an instance using default values:

```shell
timoni -n default apply opnform ./OpnForm
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	opnform: {
		appUrl:         "https://forms.example.com"
		frontUrl:       "https://forms.example.com"
		appKey:         "base64:YOUR_32_BYTE_BASE64_APP_KEY"
		jwtSecret:      "YOUR_STRONG_JWT_SECRET"
		frontApiSecret: "YOUR_STRONG_FRONT_API_SECRET"
	}
	gatewayAPI: {
		enabled: true
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "kube-system"
		}]
		hostnames: ["forms.example.com"]
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply opnform ./OpnForm \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all created Kubernetes resources:

```shell
timoni -n default delete opnform
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `opnform.appName` | string | `"OpnForm"` | Application display name (`APP_NAME`) |
| `opnform.appEnv` | string | `"production"` | Application runtime environment (`APP_ENV`) |
| `opnform.appDebug` | bool | `false` | Enable Laravel debug mode (`APP_DEBUG`) |
| `opnform.appUrl` | string | `"http://localhost:3000"` | Canonical public application URL (`APP_URL`) |
| `opnform.frontUrl` | string | `"http://localhost:3000"` | Public frontend URL (`FRONT_URL` and `NUXT_PUBLIC_APP_URL`) |
| `opnform.publicApiBase` | string | `"/api"` | Browser-facing API base path (`NUXT_PUBLIC_API_BASE`) |
| `opnform.trustedProxies` | string | `"*"` | Reverse proxy IPs/CIDRs trusted by Laravel (`TRUSTED_PROXIES`) |
| `opnform.existingSecret` | string | `""` | Existing Secret containing app secrets; skips rendering bundled Secret |
| `opnform.appKey` | string | `"base64:..."` | Laravel 32-byte AES-256 encryption key (`APP_KEY`) |
| `opnform.jwtSecret` | string | `"GENERATE_..."` | JWT signing secret (`JWT_SECRET`) |
| `opnform.frontApiSecret` | string | `"GENERATE_..."` | Shared UI-to-API secret (`FRONT_API_SECRET` and `NUXT_API_SECRET`) |
| `opnform.passportPrivateKey` | string | `""` | Optional OAuth/Passport private key (`PASSPORT_PRIVATE_KEY`) |
| `opnform.passportPublicKey` | string | `""` | Optional OAuth/Passport public key (`PASSPORT_PUBLIC_KEY`) |
| `opnform.extraEnv` | list | `[]` | Additional environment variables passed to workloads |
| `opnform.extraEnvFrom` | list | `[]` | Additional `envFrom` Secret or ConfigMap sources |
| `api.replicaCount` | int | `1` | Number of API PHP-FPM pod replicas |
| `api.image.repository` | string | `"jhumanj/opnform-api"` | OpnForm API container image repository |
| `api.image.tag` | string | `"2.10.0"` | OpnForm API container image tag |
| `api.image.digest` | string | `""` | Optional immutable OCI image digest |
| `api.image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `api.php.memoryLimit` | string | `"1G"` | PHP memory limit (`PHP_MEMORY_LIMIT`) |
| `api.php.maxExecutionTime` | string | `"600"` | PHP max execution time in seconds (`PHP_MAX_EXECUTION_TIME`) |
| `api.php.uploadMaxFilesize` | string | `"64M"` | Max upload file size (`PHP_UPLOAD_MAX_FILESIZE`) |
| `api.php.postMaxSize` | string | `"64M"` | Max HTTP POST body size (`PHP_POST_MAX_SIZE`) |
| `api.resources.requests.cpu` | string | `"100m"` | CPU request for the API container |
| `api.resources.requests.memory` | string | `"256Mi"` | Memory request for the API container |
| `api.resources.limits.cpu` | string | `"1000m"` | CPU limit for the API container |
| `api.resources.limits.memory` | string | `"1Gi"` | Memory limit for the API container |
| `api.autoscaling.enabled` | bool | `false` | Enable HorizontalPodAutoscaler for API |
| `api.autoscaling.minReplicas` | int | `2` | Minimum API replicas when autoscaling is enabled |
| `api.autoscaling.maxReplicas` | int | `5` | Maximum API replicas when autoscaling is enabled |
| `api.autoscaling.targetCPUUtilizationPercentage` | int | `70` | Target CPU utilization for API HPA |
| `api.podDisruptionBudget.enabled` | bool | `false` | Enable PodDisruptionBudget for API |
| `api.podDisruptionBudget.minAvailable` | int | `1` | Minimum available API pods |
| `api.probes.*` | map | enabled | Startup, liveness, and readiness probes (`php artisan about`) |
| `ui.replicaCount` | int | `1` | Number of Nuxt UI pod replicas |
| `ui.image.repository` | string | `"jhumanj/opnform-client"` | OpnForm UI container image repository |
| `ui.image.tag` | string | `"2.10.0"` | OpnForm UI container image tag |
| `ui.image.digest` | string | `""` | Optional immutable OCI image digest |
| `ui.image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `ui.resources.requests.cpu` | string | `"100m"` | CPU request for the UI container |
| `ui.resources.requests.memory` | string | `"256Mi"` | Memory request for the UI container |
| `ui.resources.limits.cpu` | string | `"500m"` | CPU limit for the UI container |
| `ui.resources.limits.memory` | string | `"512Mi"` | Memory limit for the UI container |
| `ui.autoscaling.enabled` | bool | `false` | Enable HorizontalPodAutoscaler for UI |
| `ui.autoscaling.minReplicas` | int | `2` | Minimum UI replicas when autoscaling is enabled |
| `ui.autoscaling.maxReplicas` | int | `5` | Maximum UI replicas when autoscaling is enabled |
| `ui.autoscaling.targetCPUUtilizationPercentage` | int | `70` | Target CPU utilization for UI HPA |
| `ui.podDisruptionBudget.enabled` | bool | `false` | Enable PodDisruptionBudget for UI |
| `ui.podDisruptionBudget.minAvailable` | int | `1` | Minimum available UI pods |
| `ui.probes.*` | map | enabled | Startup, liveness, and readiness TCP probes on port `3000` |
| `ui.podSecurityContext.*` | map | `65510:65510` | Restricted non-root pod security context for UI (`runAsNonRoot: true`, `RuntimeDefault`) |
| `ui.securityContext.*` | map | `drop: ["ALL"]` | Container security context for UI (`allowPrivilegeEscalation: false`) |
| `nginx.replicaCount` | int | `1` | Number of standalone NGINX proxy pod replicas |
| `nginx.image.repository` | string | `"nginx"` | Standalone NGINX container image repository |
| `nginx.image.tag` | string | `"1.31.11-alpine"` | Standalone NGINX container image tag |
| `nginx.image.digest` | string | `""` | Optional immutable OCI image digest |
| `nginx.image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `nginx.resources.requests.cpu` | string | `"50m"` | CPU request for NGINX |
| `nginx.resources.requests.memory` | string | `"64Mi"` | Memory request for NGINX |
| `nginx.resources.limits.cpu` | string | `"200m"` | CPU limit for NGINX |
| `nginx.resources.limits.memory` | string | `"128Mi"` | Memory limit for NGINX |
| `nginx.autoscaling.enabled` | bool | `false` | Enable HorizontalPodAutoscaler for NGINX |
| `nginx.autoscaling.minReplicas` | int | `2` | Minimum NGINX replicas when autoscaling is enabled |
| `nginx.autoscaling.maxReplicas` | int | `5` | Maximum NGINX replicas when autoscaling is enabled |
| `nginx.autoscaling.targetCPUUtilizationPercentage` | int | `70` | Target CPU utilization for NGINX HPA |
| `nginx.podDisruptionBudget.enabled` | bool | `false` | Enable PodDisruptionBudget for NGINX |
| `nginx.podDisruptionBudget.minAvailable` | int | `1` | Minimum available NGINX pods |
| `nginx.probes.*` | map | enabled | Startup, liveness, and readiness HTTP probes on `/nginx-health` |
| `worker.enabled` | bool | `true` | Deploy background Laravel queue worker |
| `worker.replicaCount` | int | `1` | Number of queue worker replicas |
| `worker.image.*` | map | `jhumanj/opnform-api:2.10.0` | Queue worker container image configuration |
| `worker.terminationGracePeriodSeconds` | int | `60` | Graceful shutdown window for in-flight queue jobs |
| `worker.resources.*` | map | `100m/256Mi` – `1000m/1Gi` | CPU and memory requests/limits for queue worker |
| `worker.probes.*` | map | enabled | Startup and liveness probes (`pgrep -f "php artisan queue:work"`) |
| `scheduler.enabled` | bool | `true` | Deploy single-replica Laravel cron scheduler |
| `scheduler.image.*` | map | `jhumanj/opnform-api:2.10.0` | Scheduler container image configuration |
| `scheduler.resources.*` | map | `50m/128Mi` – `200m/256Mi` | CPU and memory requests/limits for scheduler |
| `scheduler.probes.*` | map | enabled | Startup and liveness probes (`app:scheduler-status --mode=check`) |
| `migration.enabled` | bool | `true` | Run database migration Job on deployment |
| `postgresql.enabled` | bool | `true` | Deploy bundled PostgreSQL StatefulSet |
| `postgresql.architecture` | string | `"standalone"` | PostgreSQL architecture mode |
| `postgresql.image.repository` | string | `"docker.io/library/postgres"` | PostgreSQL container image repository |
| `postgresql.image.tag` | string | `"19.0-trixie"` | PostgreSQL container image tag |
| `postgresql.auth.database` | string | `"opnform"` | Database name created on first run |
| `postgresql.auth.username` | string | `"opnform"` | Database username created on first run |
| `postgresql.auth.password` | string | `"opnform_secret"` | Password for bundled PostgreSQL (override in production) |
| `postgresql.auth.existingSecret` | string | `""` | Existing Secret containing bundled PostgreSQL password |
| `postgresql.auth.existingSecretPasswordKey` | string | `"postgres-password"` | Key within existing Secret for PostgreSQL password |
| `postgresql.standalone.persistence.enabled` | bool | `true` | Enable persistent storage for PostgreSQL |
| `postgresql.standalone.persistence.size` | string | `"8Gi"` | Persistent Volume size requested for PostgreSQL |
| `postgresql.standalone.persistence.storageClassName` | string | `""` | Optional StorageClass for PostgreSQL PVC |
| `postgresql.resources.*` | map | `100m/256Mi` – `1000m/1Gi` | CPU and memory requests/limits for PostgreSQL |
| `postgresql.probes.*` | map | enabled | Startup, liveness, and readiness probes (`pg_isready`) |
| `postgresql.podSecurityContext.*` | map | `fsGroup: 999` | Non-root pod security context for PostgreSQL |
| `postgresql.securityContext.*` | map | `999:999`, `drop: ["ALL"]` | Non-root container security context for PostgreSQL |
| `postgresql.external.enabled` | bool | `false` | Connect to an external managed PostgreSQL (e.g. AWS RDS) |
| `postgresql.external.host` | string | `""` | External PostgreSQL hostname |
| `postgresql.external.port` | int | `5432` | External PostgreSQL TCP port |
| `postgresql.external.database` | string | `"opnform"` | External PostgreSQL database name |
| `postgresql.external.username` | string | `"opnform"` | External PostgreSQL username |
| `postgresql.external.existingSecret` | string | `""` | Existing Secret containing external PostgreSQL password |
| `postgresql.external.passwordKey` | string | `"password"` | Key within existing Secret for external PostgreSQL password |
| `redis.enabled` | bool | `true` | Deploy bundled Valkey / Redis StatefulSet |
| `redis.architecture` | string | `"standalone"` | Redis architecture mode |
| `redis.image.repository` | string | `"docker.io/valkey/valkey"` | Valkey / Redis container image repository |
| `redis.image.tag` | string | `"9.2"` | Valkey / Redis container image tag |
| `redis.auth.enabled` | bool | `false` | Enable Redis password authentication (`--requirepass`) |
| `redis.auth.password` | string | `""` | Redis password when `redis.auth.enabled` is `true` |
| `redis.auth.existingSecret` | string | `""` | Existing Secret containing Redis password |
| `redis.auth.existingSecretPasswordKey` | string | `"redis-password"` | Key within existing Secret for Redis password |
| `redis.standalone.persistence.enabled` | bool | `true` | Enable persistent storage for Redis |
| `redis.standalone.persistence.size` | string | `"1Gi"` | Persistent Volume size requested for Redis |
| `redis.standalone.persistence.storageClassName` | string | `""` | Optional StorageClass for Redis PVC |
| `redis.resources.*` | map | `50m/128Mi` – `500m/512Mi` | CPU and memory requests/limits for Redis |
| `redis.probes.*` | map | enabled | Startup, liveness, and readiness probes (`redis-cli ping`) |
| `redis.podSecurityContext.*` | map | `fsGroup: 999` | Non-root pod security context for Redis/Valkey |
| `redis.securityContext.*` | map | `999:999`, `drop: ["ALL"]` | Non-root container security context for Redis/Valkey |
| `redis.external.enabled` | bool | `false` | Connect to an external managed Redis (e.g. AWS ElastiCache) |
| `redis.external.host` | string | `""` | External Redis hostname |
| `redis.external.port` | int | `6379` | External Redis TCP port |
| `redis.external.database` | int | `0` | External Redis logical database index |
| `redis.external.existingSecret` | string | `""` | Existing Secret containing external Redis password |
| `redis.external.passwordKey` | string | `"redis-password"` | Key within existing Secret for external Redis password |
| `smtp.enabled` | bool | `false` | Enable SMTP configuration for transactional emails |
| `smtp.host` | string | `""` | SMTP server hostname (`MAIL_HOST`) |
| `smtp.port` | int | `587` | SMTP server port (`MAIL_PORT`) |
| `smtp.encryption` | string | `"tls"` | SMTP encryption protocol (`MAIL_ENCRYPTION`) |
| `smtp.fromAddress` | string | `"notifications@example.com"` | Sender email address (`MAIL_FROM_ADDRESS`) |
| `smtp.fromName` | string | `"OpnForm"` | Sender display name (`MAIL_FROM_NAME`) |
| `smtp.existingSecret` | string | `""` | Existing Secret containing SMTP credentials |
| `smtp.usernameKey` | string | `"username"` | Key within existing Secret for SMTP username |
| `smtp.passwordKey` | string | `"password"` | Key within existing Secret for SMTP password |
| `objectStorage.provider` | string | `"local"` | Storage driver for uploaded form files (`local` or `s3`) |
| `objectStorage.persistence.enabled` | bool | `true` | Create and mount shared PVC when `provider` is `local` |
| `objectStorage.persistence.size` | string | `"10Gi"` | Storage capacity requested for the uploads PVC |
| `objectStorage.persistence.storageClassName` | string | `""` | Optional StorageClass for uploads PVC |
| `objectStorage.persistence.accessMode` | string | `"ReadWriteOnce"` | PVC access mode (use `ReadWriteMany` with NFS/EFS/Longhorn or `s3` for multi-node) |
| `objectStorage.s3.bucket` | string | `""` | S3 bucket name (`AWS_BUCKET`) |
| `objectStorage.s3.region` | string | `"us-east-1"` | S3 region (`AWS_DEFAULT_REGION`) |
| `objectStorage.s3.endpoint` | string | `""` | Optional S3-compatible endpoint (`AWS_ENDPOINT`) |
| `objectStorage.s3.forcePathStyle` | bool | `false` | Force path-style S3 URLs (`AWS_USE_PATH_STYLE_ENDPOINT`) |
| `objectStorage.s3.existingSecret` | string | `""` | Existing Secret containing S3 credentials |
| `objectStorage.s3.accessKeyKey` | string | `"access-key"` | Key within existing Secret for S3 access key |
| `objectStorage.s3.secretKeyKey` | string | `"secret-key"` | Key within existing Secret for S3 secret key |
| `externalSecrets.enabled` | bool | `false` | Render External Secrets Operator `ExternalSecret` resources |
| `externalSecrets.refreshInterval` | string | `"1h"` | Default refresh interval for external secrets |
| `externalSecrets.items` | list | `[]` | Native `ExternalSecret` definitions (`name`, `labels`, `annotations`, `spec`) |
| `serviceAccount.create` | bool | `true` | Create a dedicated ServiceAccount for OpnForm pods |
| `serviceAccount.name` | string | `""` | Override name for the created ServiceAccount |
| `serviceAccount.annotations` | map | `{}` | Annotations to add to the ServiceAccount (e.g. AWS IRSA / GCP Workload Identity) |
| `serviceAccount.automountServiceAccountToken` | bool | `false` | Keep the Kubernetes API token unmounted inside pods |
| `gatewayAPI.enabled` | bool | `true` | Render Gateway API `HTTPRoute` resources |
| `gatewayAPI.annotations` | map | `{}` | Additional annotations on the `HTTPRoute` |
| `gatewayAPI.labels` | map | `{}` | Additional labels on the `HTTPRoute` |
| `gatewayAPI.parentRefs` | list | `[{name: "shared-gtw", namespace: "kube-system"}]` | Gateway parent references |
| `gatewayAPI.hostnames` | list | `["localhost", "forms.example.com"]` | Hostnames matched by the `HTTPRoute` |
| `gatewayAPI.rules` | list | `[{backend: "nginx", matches: [{path: {type: "PathPrefix", value: "/"}}]}]` | Routing rules targeting `"nginx"`, `"ui"`, or custom `backendRefs` |
| `gatewayAPI.httpRoutes` | list | `[]` | Additional `HTTPRoute` definitions for multi-route setups |
| `podSecurityContext.fsGroup` | int | `33` | File system group ID (`www-data`) for shared PHP volume ownership |
| `podSecurityContext.fsGroupChangePolicy` | string | `"OnRootMismatch"` | Only recursively `chown` volume files if root permissions mismatch |
| `podSecurityContext.seccompProfile.type` | string | `"RuntimeDefault"` | Pod-level seccomp profile |
| `securityContext.allowPrivilegeEscalation` | bool | `false` | Prevent gaining more privileges than parent process |
| `securityContext.privileged` | bool | `false` | Disallow privileged container execution |
| `securityContext.capabilities.drop` | list | `["ALL"]` | Linux kernel capabilities dropped by default |
| `securityContext.capabilities.add` | list | `["CHOWN", "DAC_OVERRIDE", "FOWNER", "NET_BIND_SERVICE", "SETGID", "SETUID"]` | Minimal capabilities required by `opnform-entrypoint` and NGINX port `80` |
| `nodeSelector` | map | `{}` | Node labels required for pod scheduling |
| `tolerations` | list | `[]` | Tolerations for pod assignment to tainted nodes |
| `affinity` | map | `{}` | Affinity and anti-affinity scheduling rules |
| `topologySpreadConstraints` | list | `[]` | Pod distribution rules across failure domains |

## Recommended values

OpnForm UI (`65510:65510`), PostgreSQL (`999:999`), and Valkey/Redis (`999:999`) run as dedicated unprivileged non-root users dropping all Linux capabilities (`drop: ["ALL"]`) with `allowPrivilegeEscalation: false` and `seccompProfile: RuntimeDefault`. For multi-replica production deployments, enable S3 storage, HPA, and PDBs:

```cue
values: {
	ui: {
		autoscaling: {
			enabled:     true
			minReplicas: 2
			maxReplicas: 5
		}
		podDisruptionBudget: {
			enabled:      true
			minAvailable: 1
		}
		podSecurityContext: {
			runAsUser:    65510
			runAsGroup:   65510
			runAsNonRoot: true
			fsGroup:      65510
			seccompProfile: {
				type: "RuntimeDefault"
			}
		}
		securityContext: {
			allowPrivilegeEscalation: false
			capabilities: {
				drop: ["ALL"]
			}
		}
	}
	api: {
		autoscaling: {
			enabled:     true
			minReplicas: 2
			maxReplicas: 5
		}
		podDisruptionBudget: {
			enabled:      true
			minAvailable: 1
		}
	}
	nginx: {
		podDisruptionBudget: {
			enabled:      true
			minAvailable: 1
		}
	}
	objectStorage: {
		provider: "s3"
		s3: {
			bucket:         "opnform-uploads"
			region:         "us-east-1"
			existingSecret: "opnform-s3-credentials"
		}
	}
}
```

## Additional Resources
- [Official OpnForm Website](https://opnform.com/)
- [Official OpnForm Repository](https://github.com/JhumanJ/OpnForm)
- [OpnForm Documentation](https://docs.opnform.com/)
- [Full Environment Variable Reference](https://github.com/OpnForm/OpnForm/blob/main/api/.env.example)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 0.1.1 - 2026-12-31
- **Changed:** Upgraded OpnForm API, Worker, and Scheduler container images from `2.8.6` to `2.10.0` (`jhumanj/opnform-api:2.10.0`).
- **Changed:** Upgraded OpnForm UI container image from `2.8.6` to `2.10.0` (`jhumanj/opnform-client:2.10.0`).
- **Changed:** Upgraded NGINX reverse proxy image from `1.31.10-alpine` to `1.31.11-alpine` (`nginx:1.31.11-alpine`).

### 0.1.0 - 2026-12-01
- **Added:** Standalone NGINX reverse proxy Deployment (`nginx:1.31.10-alpine`), HorizontalPodAutoscaler (`api`, `ui`, `nginx`), PodDisruptionBudget (`api`, `ui`, `nginx`), and shared `opnform-storage` PersistentVolumeClaim.
- **Changed:** Upgraded NGINX reverse proxy image to `1.31.10-alpine` and routed `NUXT_PRIVATE_API_BASE` through standalone `nginx`.

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the OpnForm module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| OpnForm API (`opnform-api`) | Deployment | 10 points | ✅ |
| OpnForm UI (`opnform-ui`) | Deployment | 13 points | ✅ |
| Standalone NGINX (`opnform-nginx`) | Deployment | 10 points | ✅ |
| Queue Worker (`opnform-worker`) | Deployment | 10 points | ✅ |
| Scheduler (`opnform-scheduler`) | Deployment | 10 points | ✅ |
| PostgreSQL (`opnform-db`) | StatefulSet | 13 points | ✅ |
| Redis / Valkey (`opnform-redis`) | StatefulSet | 13 points | ✅ |
