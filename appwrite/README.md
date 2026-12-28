# Appwrite

## Description
[Appwrite](https://appwrite.io/) is an open-source, self-hosted backend-as-a-service (BaaS) platform that provides web, mobile, and Flutter developers with ready-to-use APIs for authentication, databases, file storage, realtime WebSockets, messaging, and serverless functions.

> [!NOTE]
> On first boot, Appwrite has no hardcoded admin password. With `_APP_CONSOLE_WHITELIST_ROOT=enabled`, open the Console UI and register an account — the first registered user automatically becomes the root/admin account, and public Console sign-ups are locked thereafter.

## Application Information
- **Version:** 2.8.2
- **Upstream Project:** [https://github.com/appwrite/appwrite](https://github.com/appwrite/appwrite)
- **Container Base:** [docker.io/appwrite/appwrite](https://hub.docker.com/r/appwrite/appwrite) (`docker.io/appwrite/appwrite:2.8.2`) and [docker.io/appwrite/new](https://hub.docker.com/r/appwrite/new) (`docker.io/appwrite/new:1.2.533-self-hosted`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **Appwrite API (`deploy-api`, `svc-api`):** Primary HTTP API server running `docker.io/appwrite/appwrite:2.8.2` (`php -e app/http.php`) on port 80, with init containers waiting for MariaDB and Redis before startup and `/v1/health/version` health probes.
- **Appwrite Console (`deploy-console`, `svc-console`):** Web dashboard running `docker.io/appwrite/new:1.2.533-self-hosted` on container port 3000 exposed via ClusterIP service port 80.
- **Appwrite Realtime (`deploy-realtime`, `svc-realtime`):** WebSocket server running `php -e app/realtime.php` on port 80, waiting for DB, Redis, and the Appwrite schema before starting.
- **Appwrite Workers (`deploy-worker-*`):** 13 active background queue worker Deployments by default (`jobs`, `screenshots`, `notifications`, `webhooks`, `deletes`, `databases`, `builds`, `certificates`, `functions`, `messaging`, `migrations`, `stats-resources`, `stats-usage`; `executions` and `mails` disabled by default as removed in Appwrite 2.8.x).
- **Schedulers & Maintenance (`deploy-scheduler-*`, `deploy-maintenance`, `deploy-task-stats-resources`):** Scheduled task Deployments (`functions`, `messages`, optional `executions`), automated `maintenance` housekeeping, and optional `task-stats-resources` (when `appwrite.usageStats: "enabled"`).
- **Application Secrets (`secret-appwrite`, `secret-database`, `secret-redis`, `secret-backup`, `external-secret`):** Manages `appwrite-openssl-key`, `appwrite-jwt-secret`, optional SMTP/external DB/Redis/S3 credentials, or delegates credential management to an External Secrets Operator `ExternalSecret`.
- **Shared Storage (`pvc-uploads`, `pvc-cache`, `pvc-certificates`, `pvc-functions`, `pvc-builds`, `pvc-sites`):** PersistentVolumeClaims mounted across Appwrite workloads (or `emptyDir` when `persistence.enabled: false`).
- **MariaDB (`mariadb-sts`, `mariadb-svc`, `mariadb-svc-headless`, `mariadb-secret`, `mariadb-config`, `mariadb-initdb`):** Dedicated standalone MariaDB StatefulSet (`docker.io/library/mariadb:13.1.2`) with persistent storage (`8Gi`), headless and ClusterIP services, bootstrap init script, and automated auth secret.
- **Redis / Valkey (`redis-sts`, `redis-svc-client`, `redis-svc-headless`, `redis-secret`, `redis-config`):** Dedicated standalone Valkey/Redis StatefulSet (`docker.io/valkey/valkey:9.2`) with persistent storage (`2Gi`) and password authentication.
- **Gateway API (`httproute`):** Optional Gateway API `HTTPRoute` routing `/v1/realtime` → Realtime, `/v1` → API, and `/` → Console.
- **Backup (`backup-cronjob`, `backup-scripts`, `backup-sa`, `secret-backup`):** Optional scheduled MariaDB `mysqldump` CronJob uploading compressed backups to S3-compatible storage (supports static credentials or Pod Identity / IRSA).
- **ServiceAccount (`sa`):** Dedicated unprivileged Kubernetes ServiceAccount with `automountServiceAccountToken: false`.

## Prerequisites
- Kubernetes cluster v1.26+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- Gateway API controller (e.g. Envoy Gateway) for routing `/`, `/v1`, and `/v1/realtime`

## Install

To create an instance using default values:

```shell
timoni -n default apply appwrite ./appwrite
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	appwrite: {
		domain:       "appwrite.example.com"
		openSslKeyV1: "replace-with-64-char-hex-encryption-key"
	}
	gateway: {
		enabled:   true
		hostnames: ["appwrite.example.com"]
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "evocloud-ns"
		}]
	}
	mariadb: {
		auth: {
			password:     "change-me-mariadb-user-password"
			rootPassword: "change-me-mariadb-root-password"
		}
	}
	redis: {
		auth: {
			password: "change-me-redis-password"
		}
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply appwrite ./appwrite \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all created Kubernetes resources:

```shell
timoni -n default delete appwrite
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `nameOverride` | string | `""` | Override the module name used in resource naming |
| `fullnameOverride` | string | `""` | Override the full release name used in resource naming |
| `commonLabels` | map | `{}` | Labels added to every resource created by this module |
| `commonAnnotations` | map | `{}` | Annotations added to every module-owned resource |
| `image.repository` | string | `"docker.io/appwrite/appwrite"` | Appwrite server container image repository |
| `image.tag` | string | `"2.8.2"` | Appwrite server container image tag |
| `image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `console.containerPort` | int | `3000` | HTTP port listened on by the Appwrite Console process |
| `console.servicePort` | int | `80` | Cluster-facing Console Service port |
| `console.image.repository` | string | `"docker.io/appwrite/new"` | Appwrite Console container image repository |
| `console.image.tag` | string | `"1.2.533-self-hosted"` | Appwrite Console container image tag |
| `console.image.pullPolicy` | string | `"IfNotPresent"` | Console image pull policy |
| `console.resources` | map | `50m/128Mi` req, `500m/512Mi` lim | CPU/memory requests and limits for Console pods |
| `imagePullSecrets` | list | `[]` | Secrets for authenticating against private container registries |
| `appwrite.locale` | string | `"en"` | Appwrite project locale (ISO 639-1) |
| `appwrite.domain` | string | `""` | Domain used for API and Console (auto-detected from Gateway hostnames when empty) |
| `appwrite.openSslKeyV1` | string | `""` | 64-char hex encryption key (deterministically derived if empty) |
| `appwrite.existingSecret` | string | `""` | Existing Secret containing Appwrite secrets |
| `appwrite.existingSecretOpenSslKey` | string | `"appwrite-openssl-key"` | Key for the OpenSSL encryption key in `appwrite.existingSecret` |
| `appwrite.existingSecretJwtKey` | string | `"appwrite-jwt-secret"` | Key for the internal JWT secret in `appwrite.existingSecret` |
| `appwrite.logging.provider` | string | `""` | Deprecated compatibility field (`""`, `"default"`, or `"sentry"`) |
| `appwrite.logging.format` | string | `"pretty"` | Container log format (`pretty` or `json`) |
| `appwrite.logging.sentryDsn` | string | `""` | Sentry DSN (`sentry://...`) for error tracking |
| `appwrite.smtp.host` | string | `""` | SMTP server hostname for outgoing emails |
| `appwrite.smtp.port` | string/int | `""` | SMTP server port |
| `appwrite.smtp.secure` | string | `""` | SMTP TLS/SSL security mode |
| `appwrite.smtp.username` | string | `""` | SMTP authentication username |
| `appwrite.smtp.password` | string | `""` | SMTP authentication password |
| `appwrite.smtp.existingSecret` | string | `""` | Existing Secret containing SMTP password |
| `appwrite.smtp.existingSecretPasswordKey` | string | `"smtp-password"` | Key for SMTP password in existing Secret |
| `appwrite.usageStats` | string | `"disabled"` | Usage statistics collection (`enabled` requires `_APP_CONNECTIONS_DB_USAGE`) |
| `appwrite.graphql` | string | `"enabled"` | Enable or disable GraphQL API (`enabled` or `disabled`) |
| `appwrite.functions.timeout` | int | `900` | Max function execution timeout in seconds |
| `appwrite.functions.runtimes` | string | `""` | Comma-separated list of allowed function runtimes |
| `appwrite.storage.limit` | int | `30000000` | Max file upload size in bytes (30MB) |
| `appwrite.storage.antivirus` | string | `"disabled"` | Antivirus scanning (`enabled` or `disabled`) |
| `appwrite.extraEnv` | list | `[]` | Additional environment variables applied to all Appwrite pods |
| `api.replicaCount` | int | `1` | Number of API server replicas |
| `api.containerPort` | int | `80` | HTTP port listened on by the API process |
| `api.resources` | map | `100m/256Mi` req, `1000m/1Gi` lim | CPU/memory requests and limits for API pods |
| `api.nodeSelector` | map | `{}` | Node selector overrides for API pods |
| `api.tolerations` | list | `[]` | Tolerations overrides for API pods |
| `api.podAnnotations` | map | `{}` | Pod annotations for API pods |
| `realtime.replicaCount` | int | `1` | Number of Realtime server replicas |
| `realtime.containerPort` | int | `80` | WebSocket port listened on by the Realtime process |
| `realtime.servicePort` | int | `80` | Cluster-facing Realtime Service port |
| `realtime.resources` | map | `100m/256Mi` req, `500m/512Mi` lim | CPU/memory requests and limits for Realtime pods |
| `realtime.nodeSelector` | map | `{}` | Node selector overrides for Realtime pods |
| `realtime.tolerations` | list | `[]` | Tolerations overrides for Realtime pods |
| `realtime.podAnnotations` | map | `{}` | Pod annotations for Realtime pods |
| `workers.resources` | map | `50m/128Mi` req, `500m/512Mi` lim | Default CPU/memory requests and limits for all worker pods |
| `workers.<name>.enabled` | bool | `true` (`audits`, `executions`, `mails`: `false`) | Toggle each worker Deployment (`audits`, `executions`, and `mails` removed upstream) |
| `workers.<name>.replicaCount` | int | `1` | Replica count for an individual worker Deployment |
| `workers.<name>.resources` | map | `{}` | Per-worker resource overrides (falls back to `workers.resources`) |
| `schedulers.functions.enabled` | bool | `true` | Enable functions scheduler Deployment |
| `schedulers.messages.enabled` | bool | `true` | Enable messages scheduler Deployment |
| `schedulers.executions.enabled` | bool | `false` | Enable executions scheduler Deployment |
| `schedulers.<name>.resources` | map | `50m/128Mi` req, `250m/256Mi` lim | CPU/memory requests and limits for scheduler pods |
| `maintenance.enabled` | bool | `true` | Enable maintenance task Deployment |
| `maintenance.resources` | map | `50m/128Mi` req, `250m/256Mi` lim | CPU/memory requests and limits for maintenance pod |
| `tasks.statsResources.enabled` | bool | `true` | Deploy `task-stats-resources` when `appwrite.usageStats: "enabled"` |
| `tasks.statsResources.resources` | map | `50m/128Mi` req, `250m/256Mi` lim | CPU/memory requests and limits for stats-resources task pod |
| `database.adapter` | string | `"mariadb"` | Database adapter (`_APP_DB_ADAPTER`) |
| `database.mode` | string | `"auto"` | Database mode (`auto` or `external`) |
| `database.external.host` | string | `""` | External MariaDB hostname |
| `database.external.port` | int | `3306` | External MariaDB port |
| `database.external.rootUser` | string | `"root"` | External MariaDB root user for schema migrations |
| `database.external.rootPassword` | string | `""` | External MariaDB root password |
| `database.external.name` | string | `"appwrite"` | External database name |
| `database.external.existingSecret` | string | `""` | Existing Secret containing external database root password |
| `database.external.existingSecretPasswordKey` | string | `"mariadb-root-password"` | Key in existing Secret for external database root password |
| `mariadb.enabled` | bool | `true` | Deploy bundled standalone MariaDB StatefulSet |
| `mariadb.architecture` | string | `"standalone"` | MariaDB architecture mode |
| `mariadb.image.repository` | string | `"docker.io/library/mariadb"` | MariaDB container image repository |
| `mariadb.image.tag` | string | `"13.1.2"` | MariaDB container image tag |
| `mariadb.auth.database` | string | `"appwrite"` | Database name created on bootstrap |
| `mariadb.auth.username` | string | `"appwrite"` | Database user created on bootstrap |
| `mariadb.auth.password` | string | `""` | Password for the MariaDB application user |
| `mariadb.auth.rootPassword` | string | `""` | Root password for MariaDB (derived if empty) |
| `mariadb.podSecurityContext` | map | `fsGroup: 999`, `RuntimeDefault` | Pod security context for MariaDB pods |
| `mariadb.securityContext` | map | `999:999`, non-root, drop `ALL` | Container security context for MariaDB pods |
| `mariadb.standalone.persistence.enabled` | bool | `true` | Enable persistent storage for MariaDB |
| `mariadb.standalone.persistence.size` | string | `"8Gi"` | Persistent Volume size for MariaDB |
| `mariadb.standalone.resources` | map | `250m/512Mi` req, `500m/1Gi` lim | CPU/memory requests and limits for MariaDB pods |
| `mariadb.config.myCnf` | string | `"[mariadbd]\ninnodb_flush_method = fsync"` | Extra `my.cnf` configuration |
| `cache.mode` | string | `"auto"` | Cache mode (`auto` or `external`) |
| `cache.external.host` | string | `""` | External Redis hostname |
| `cache.external.port` | int | `6379` | External Redis port |
| `cache.external.password` | string | `""` | External Redis password |
| `cache.external.existingSecret` | string | `""` | Existing Secret containing external Redis password |
| `cache.external.existingSecretPasswordKey` | string | `"redis-password"` | Key in existing Secret for external Redis password |
| `redis.enabled` | bool | `true` | Deploy bundled standalone Redis/Valkey StatefulSet |
| `redis.architecture` | string | `"standalone"` | Redis architecture mode |
| `redis.image.repository` | string | `"docker.io/valkey/valkey"` | Redis/Valkey container image repository |
| `redis.image.tag` | string | `"9.2"` | Redis/Valkey container image tag |
| `redis.auth.enabled` | bool | `true` | Enable Redis password authentication |
| `redis.auth.password` | string | `""` | Redis password (derived if empty) |
| `redis.podSecurityContext` | map | `fsGroup: 999`, `RuntimeDefault` | Pod security context for Redis pods |
| `redis.securityContext` | map | `999:999`, non-root, drop `ALL` | Container security context for Redis pods |
| `redis.standalone.persistence.enabled` | bool | `true` | Enable persistent storage for Redis |
| `redis.standalone.persistence.size` | string | `"2Gi"` | Persistent Volume size for Redis |
| `redis.standalone.args` | list | `["--maxmemory", "512mb", "--maxmemory-policy", "allkeys-lru"]` | Extra arguments passed to `redis-server` |
| `redis.standalone.resources` | map | `100m/128Mi` req, `500m/512Mi` lim | CPU/memory requests and limits for Redis pods |
| `persistence.enabled` | bool | `true` | Enable shared PVCs for Appwrite data |
| `persistence.storageClass` | string | `""` | StorageClass for shared PVCs (`RWX` required when replicas > 1) |
| `persistence.accessModes` | list | `["ReadWriteOnce"]` | Access modes for shared PVCs |
| `persistence.uploads.size` | string | `"10Gi"` | PVC size for file uploads |
| `persistence.cache.size` | string | `"2Gi"` | PVC size for file disk cache |
| `persistence.certificates.size` | string | `"1Gi"` | PVC size for SSL certificates |
| `persistence.functions.size` | string | `"5Gi"` | PVC size for function source archives |
| `persistence.builds.size` | string | `"5Gi"` | PVC size for function/site builds |
| `persistence.sites.size` | string | `"5Gi"` | PVC size for hosted sites |
| `service.type` | string | `"ClusterIP"` | Kubernetes Service type for Appwrite API |
| `service.port` | int | `80` | Port exposed by the API Service |
| `service.annotations` | map | `{}` | Annotations to attach to the API Service |
| `service.ipFamilyPolicy` | string | `""` | Dual-stack `ipFamilyPolicy` |
| `service.ipFamilies` | list | `[]` | Dual-stack `ipFamilies` |
| `serviceAccount.create` | bool | `true` | Create a dedicated ServiceAccount for Appwrite pods |
| `serviceAccount.name` | string | `""` | Override name for the ServiceAccount |
| `serviceAccount.annotations` | map | `{}` | Annotations to add to the ServiceAccount |
| `serviceAccount.automountServiceAccountToken` | bool | `false` | Mount Kubernetes API token into application pods |
| `podSecurityContext` | map | `seccompProfile: RuntimeDefault` | Pod security context for Appwrite pods |
| `securityContext` | map | `allowPrivilegeEscalation: false`, drop `ALL` | Container security context for Appwrite pods |
| `livenessProbe` | map | `enabled: true`, `30s/20s/5s/6` | Liveness probe settings for API, Console, and Realtime |
| `readinessProbe` | map | `enabled: true`, `15s/10s/5s/6` | Readiness probe settings for API, Console, and Realtime |
| `startupProbe` | map | `enabled: true`, `10s/10s/5s/30` | Startup probe settings for API, Console, and Realtime |
| `backup.enabled` | bool | `false` | Enable scheduled MariaDB backup CronJob to S3 |
| `backup.schedule` | string | `"0 3 * * *"` | Cron schedule for MariaDB backups |
| `backup.s3.endpoint` | string | `""` | S3-compatible endpoint URL |
| `backup.s3.bucket` | string | `""` | S3 bucket name |
| `backup.s3.credentialsFromPodIdentity` | bool | `false` | Use EKS Pod Identity or IRSA instead of static S3 credentials |
| `nodeSelector` | map | `{}` | Node labels required for pod scheduling |
| `tolerations` | list | `[]` | Tolerations for pod assignment to tainted nodes |
| `affinity` | map | unset | Affinity and anti-affinity scheduling rules |
| `topologySpreadConstraints` | list | `[]` | Pod distribution rules across failure domains |
| `priorityClassName` | string | `""` | PriorityClass assigned to pods |
| `terminationGracePeriodSeconds` | int | `60` | Seconds to wait before forcibly terminating pods |
| `extraEnv` | list | `[]` | Additional environment variables applied to Appwrite containers |
| `extraVolumes` | list | `[]` | Additional volumes mounted into Appwrite pods |
| `extraVolumeMounts` | list | `[]` | Additional volume mounts in Appwrite containers |
| `gateway.enabled` | bool | `true` | Enable Gateway API `HTTPRoute` resource |
| `gateway.annotations` | map | `{}` | Annotations for the `HTTPRoute` |
| `gateway.hostnames` | list | `["appwrite.example.com"]` | Hostnames matched by the `HTTPRoute` |
| `gateway.parentRefs` | list | `[{name: "shared-gtw", namespace: "evocloud-ns"}]` | Target Gateway references |
| `gateway.rules` | list | `/v1/realtime` → `realtime`, `/v1` → `api`, `/` → `console` | HTTPRoute path matching rules and backendRefs |
| `externalSecrets.enabled` | bool | `false` | Enable External Secrets Operator `ExternalSecret` resource |
| `externalSecrets.apiVersion` | string | `"external-secrets.io/v1"` | ExternalSecret API version |
| `externalSecrets.secretStoreRef` | map | `kind: "ClusterSecretStore"` | SecretStore / ClusterSecretStore reference |
| `externalSecrets.data` | list | `[]` | Key mappings (must include `appwrite.existingSecretOpenSslKey`) |

## Recommended values

For production deployments, supply explicit secrets (or enable `externalSecrets`), keep `automountServiceAccountToken: false`, enforce `RuntimeDefault` seccomp with `capabilities.drop: ["ALL"]`, and enable MariaDB S3 backups:

```cue
values: {
	appwrite: {
		domain:         "appwrite.example.com"
		existingSecret: "appwrite-credentials"
	}
	externalSecrets: {
		enabled: true
		secretStoreRef: {
			name: "cluster-secret-store"
			kind: "ClusterSecretStore"
		}
		data: [
			{secretKey: "appwrite-openssl-key", remoteRef: key: "appwrite/openssl-key"},
			{secretKey: "appwrite-jwt-secret", remoteRef: key: "appwrite/jwt-secret"},
		]
	}
	podSecurityContext: {
		seccompProfile: {
			type: "RuntimeDefault"
		}
	}
	securityContext: {
		allowPrivilegeEscalation: false
		readOnlyRootFilesystem:   false
		capabilities: {
			drop: ["ALL"]
		}
	}
	backup: {
		enabled: true
		s3: {
			endpoint:       "https://s3.amazonaws.com"
			bucket:         "appwrite-backups"
			existingSecret: "appwrite-backup-s3"
		}
	}
}
```

## Additional Resources
- [Official Appwrite Website](https://appwrite.io/)
- [Official Appwrite Repository](https://github.com/appwrite/appwrite)
- [Appwrite Documentation](https://appwrite.io/docs)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 0.1.1 - 2026-12-28
- **Changed:** Upgraded Appwrite server container image from `2.7.5` to `2.8.2` (`docker.io/appwrite/appwrite:2.8.2`).
- **Changed:** Upgraded Appwrite Console container image to `1.2.533-self-hosted` (`docker.io/appwrite/new:1.2.533-self-hosted`).
- **Fixed:** Disabled `workers.executions` and `workers.mails` by default since `worker-executions` and `worker-mails` executables were removed in Appwrite `2.8.2`.
- **Changed:** Synced `images.cue` with bundled MariaDB (`13.1.2`) and Valkey (`9.2`) versions.

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Appwrite module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| Appwrite API (`appwrite-api`) | Deployment | 11 points | ✅ |
| Appwrite Console (`appwrite-console`) | Deployment | 10 points | ⚠️ |
| Appwrite Realtime (`appwrite-realtime`) | Deployment | 11 points | ✅ |
| Appwrite Workers (`appwrite-worker-*`) | Deployment | 11 points | ✅ |
| Appwrite Schedulers (`appwrite-scheduler-*`) | Deployment | 11 points | ✅ |
| Appwrite Maintenance (`appwrite-maintenance`) | Deployment | 11 points | ✅ |
| MariaDB (`appwrite-mariadb`) | StatefulSet | 13 points | ✅ |
| Redis / Valkey (`appwrite-redis`) | StatefulSet | 13 points | ✅ |
