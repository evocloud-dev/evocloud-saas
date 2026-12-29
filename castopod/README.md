# Castopod

## Description
[Castopod](https://castopod.org/) is an open-source, self-hosted podcast hosting platform built for podcasters who want to engage and interact with their audience. It features built-in Fediverse (ActivityPub) integration, Podcasting 2.0 support, privacy-preserving analytics, monetization hooks, and multi-podcast management.

> [!NOTE]
> On first boot, the `setup` init container waits for MariaDB, generates `/var/www/html/.env`, runs database migrations, and—when `castopod.admin.create: true`—creates the initial superadmin account automatically. If `castopod.admin.password` or `analytics.salt` are left empty without an `existingSecret`, deterministic fallback values are derived from the instance namespace and name; for production deployments, supply explicit values or reference existing Kubernetes Secrets.

## Application Information
- **Version:** 1.15.8
- **Upstream Project:** [https://code.castopod.org/adaures/castopod](https://code.castopod.org/adaures/castopod)
- **Container Base:** [docker.io/castopod/castopod](https://hub.docker.com/r/castopod/castopod) (`docker.io/castopod/castopod:1.15.8`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **Castopod Application (`deploy`, `svc`):** Primary FrankenPHP web server (`docker.io/castopod/castopod:1.15.8`) listening on port `8080` (exposed via ClusterIP Service port `80`), with a `setup` init container for MariaDB readiness/bootstrap/migrations/superadmin creation, `/healthcheck` startup/liveness/readiness probes, and an optional `scheduler` (`supercronic`) sidecar container running `spark tasks:run`.
- **Application Secrets (`analytics-secret`, `admin-secret`, `db-secret`, `backup-secret`):** Manages `analytics-salt`, `admin-password`, optional external database password, and optional S3 backup credentials (each skipped when its corresponding `existingSecret` is provided).
- **Persistent Storage (`pvc`):** PersistentVolumeClaim (`-data`, default `10Gi`, `ReadWriteOnce`) mounted at `/var/www/html/writable` and `/var/www/html/public/media` (`subPath: public-media`), or `emptyDir` when `persistence.enabled: false`.
- **MariaDB (`mariadb-sts`, `mariadb-svc`, `mariadb-headless`, `mariadb-secret`, `mariadb-config`, `mariadb-initdb`):** Dedicated standalone MariaDB StatefulSet (`docker.io/library/mariadb:13.1.2`) with persistent storage (`8Gi`), headless and ClusterIP services, `my.cnf` config, bootstrap init script, and automated auth secret.
- **Redis / Valkey (`redis-sts`, `redis-client`, `redis-headless`, `redis-secret`, `redis-config`):** Dedicated standalone Valkey/Redis StatefulSet (`docker.io/valkey/valkey:9.2`) with persistent storage (`8Gi`), password authentication (`--requirepass`), headless and client services, and `redis-standalone.conf`.
- **Ingress (`ingress`):** Optional `networking.k8s.io/v1` Ingress for external HTTP/HTTPS access with TLS support.
- **Gateway API (`httproute-*`):** Optional `gateway.networking.k8s.io/v1` `HTTPRoute` resources routing traffic to the Castopod Service by default.
- **S3 Backup (`backup-cronjob`, `backup-scripts`, `backup-sa`, `backup-secret`):** Optional scheduled CronJob archiving `/var/www/html/writable` (including uploaded media) with `busybox:1.37` and uploading compressed archives to S3-compatible storage using `helmforge/mc:1.0.0` (supports static S3 credentials or EKS Pod Identity / IRSA).
- **ServiceAccount (`sa`):** Optional dedicated Kubernetes ServiceAccount with `automountServiceAccountToken: false`.

## Prerequisites
- Kubernetes cluster v1.26+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- An Ingress controller (e.g. Traefik, NGINX) or Gateway API controller for external HTTPS access

## Install

To create an instance using default values:

```shell
timoni -n default apply castopod ./castopod
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	castopod: {
		baseURL: "https://podcast.example.com"
		admin: {
			username: "owner"
			email:    "owner@example.com"
			password: "change-me-strong-password"
		}
	}
	analytics: {
		salt: "replace-with-64-char-hex-analytics-salt"
	}
	ingress: {
		enabled:          true
		ingressClassName: "traefik"
		annotations: {
			"cert-manager.io/cluster-issuer": "letsencrypt-prod"
		}
		hosts: [{
			host: "podcast.example.com"
		}]
		tls: [{
			hosts: ["podcast.example.com"]
			secretName: "castopod-tls"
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
timoni -n default apply castopod ./castopod \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all created Kubernetes resources:

```shell
timoni -n default delete castopod
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `global` | map | `{}` | Global values shared across components |
| `nameOverride` | string | `""` | Override the component name used in resource naming |
| `fullnameOverride` | string | `""` | Override the full name used in resource naming |
| `commonLabels` | map | `{}` | Labels added to every resource created by this module |
| `commonAnnotations` | map | `{}` | Annotations added to every module-owned resource |
| `metadata.labels` | map | `{}` | Timoni standard labels applied to all resources |
| `metadata.annotations` | map | unset | Timoni standard annotations applied to all resources |
| `image.repository` | string | `"docker.io/castopod/castopod"` | Castopod container image repository |
| `image.tag` | string | `"1.15.8"` | Pinned Castopod image tag (floating tags are rejected) |
| `image.digest` | string | `""` | Optional immutable image digest |
| `image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `imagePullSecrets` | list | `[]` | Secrets for authenticating against private container registries |
| `replicas` | int | `1` | Number of Castopod pod replicas |
| `castopod.baseURL` | string | `""` | Public base URL with scheme and no trailing slash (auto-derived from Ingress, HTTPRoute, or `http://localhost:8080`) |
| `castopod.mediaBaseURL` | string | `""` | Base URL for media files (defaults to `baseURL` when empty) |
| `castopod.port` | int | `8080` | FrankenPHP HTTP listener port inside the container (`1024-65535`) |
| `castopod.adminGateway` | string | `"cp-admin"` | Admin area URL path segment |
| `castopod.authGateway` | string | `"cp-auth"` | Authentication area URL path segment |
| `castopod.extraEnv` | list | `[]` | Extra environment variables (`CP_*` rendered into `.env` by `setup`) |
| `castopod.admin.create` | bool | `true` | Create the instance superadmin during setup if none exists |
| `castopod.admin.username` | string | `"admin"` | Superadmin username |
| `castopod.admin.email` | string | `"admin@example.com"` | Superadmin email address |
| `castopod.admin.password` | string | `""` | Superadmin password (min 8 chars when set; derived if empty) |
| `castopod.admin.existingSecret` | string | `""` | Existing Secret containing the superadmin password |
| `castopod.admin.existingSecretPasswordKey` | string | `"admin-password"` | Key in `castopod.admin.existingSecret` |
| `setup.databaseWaitTimeoutSeconds` | int | `300` | Seconds the `setup` init container waits for MariaDB |
| `setup.resources` | map | `100m/128Mi` req, `500m/512Mi` lim | CPU/memory requests and limits for the `setup` init container |
| `scheduler.enabled` | bool | `true` | Run the Castopod `supercronic` task scheduler as a sidecar |
| `scheduler.resources` | map | `50m/128Mi` req, `250m/256Mi` lim | CPU/memory requests and limits for the `scheduler` container |
| `analytics.salt` | string | `""` | Analytics hashing salt (derived deterministically if empty) |
| `analytics.existingSecret` | string | `""` | Existing Secret containing the analytics salt |
| `analytics.existingSecretKey` | string | `"analytics-salt"` | Key in `analytics.existingSecret` |
| `database.external.host` | string | `""` | External MariaDB hostname (required when `mariadb.enabled: false`) |
| `database.external.port` | string | `"3306"` | External MariaDB port |
| `database.external.name` | string | `"castopod"` | External database name |
| `database.external.username` | string | `"castopod"` | External database username |
| `database.external.password` | string | `""` | Inline external database password (stored in `<name>-db` Secret) |
| `database.external.existingSecret` | string | `""` | Existing Secret containing the external database password |
| `database.external.existingSecretPasswordKey` | string | `"password"` | Key in `database.external.existingSecret` |
| `mariadb.enabled` | bool | `true` | Deploy bundled standalone MariaDB StatefulSet |
| `mariadb.architecture` | string | `"standalone"` | MariaDB architecture mode |
| `mariadb.image.repository` | string | `"docker.io/library/mariadb"` | MariaDB container image repository |
| `mariadb.image.tag` | string | `"13.1.2"` | MariaDB container image tag |
| `mariadb.auth.database` | string | `"castopod"` | Database name created on bootstrap |
| `mariadb.auth.username` | string | `"castopod"` | Database user created on bootstrap |
| `mariadb.auth.password` | string | `""` | MariaDB application user password (derived if empty) |
| `mariadb.auth.rootPassword` | string | `""` | MariaDB root password (derived if empty) |
| `mariadb.auth.existingSecret` | string | `""` | Existing Secret containing MariaDB credentials |
| `mariadb.auth.existingSecretUserPasswordKey` | string | `"mariadb-user-password"` | Key in existing Secret for the MariaDB user password |
| `mariadb.persistence.enabled` | bool | `true` | Enable persistent storage for MariaDB |
| `mariadb.persistence.storageClass` | string | `""` | StorageClass for MariaDB PVC |
| `mariadb.persistence.accessMode` | string | `"ReadWriteOnce"` | Access mode for MariaDB PVC |
| `mariadb.persistence.size` | string | `"8Gi"` | Persistent Volume size for MariaDB |
| `mariadb.resources` | map | `250m/512Mi` req, `500m/1Gi` lim | CPU/memory requests and limits for MariaDB pods |
| `mariadb.podSecurityContext` | map | `fsGroup: 999`, `OnRootMismatch`, `RuntimeDefault` | Pod security context for MariaDB pods |
| `mariadb.securityContext` | map | `999:999`, non-root, drop `ALL` | Container security context for MariaDB pods |
| `redis.enabled` | bool | `true` | Deploy bundled standalone Redis StatefulSet |
| `redis.architecture` | string | `"standalone"` | Redis architecture mode |
| `redis.image.repository` | string | `"docker.io/valkey/valkey"` | Redis/Valkey container image repository |
| `redis.image.tag` | string | `"9.2"` | Redis/Valkey container image tag |
| `redis.host` | string | `""` | Override Redis hostname (defaults to `<name>-redis-client`) |
| `redis.port` | string | `"6379"` | Redis port |
| `redis.auth.enabled` | bool | `true` | Enable Redis password authentication (required by Castopod) |
| `redis.auth.password` | string | `""` | Redis password (derived if empty) |
| `redis.auth.existingSecret` | string | `""` | Existing Secret containing the Redis password |
| `redis.auth.existingSecretPasswordKey` | string | `"redis-password"` | Key in `redis.auth.existingSecret` |
| `redis.persistence.enabled` | bool | `true` | Enable persistent storage for Redis |
| `redis.persistence.storageClass` | string | `""` | StorageClass for Redis PVC |
| `redis.persistence.accessMode` | string | `"ReadWriteOnce"` | Access mode for Redis PVC |
| `redis.persistence.size` | string | `"8Gi"` | Persistent Volume size for Redis |
| `redis.resources` | map | `100m/128Mi` req, `250m/256Mi` lim | CPU/memory requests and limits for Redis pods |
| `redis.podSecurityContext` | map | `fsGroup: 999`, `RuntimeDefault` | Pod security context for Redis pods |
| `redis.securityContext` | map | `999:999`, non-root, drop `ALL` | Container security context for Redis pods |
| `persistence.enabled` | bool | `true` | Enable PVC for `/var/www/html/writable` and `/var/www/html/public/media` |
| `persistence.existingClaim` | string | `""` | Existing PVC name to reuse |
| `persistence.storageClass` | string | `""` | StorageClass for Castopod data PVC |
| `persistence.accessMode` | string | `"ReadWriteOnce"` | Access mode for Castopod data PVC |
| `persistence.size` | string | `"10Gi"` | Size of the Castopod data PVC |
| `persistence.annotations` | map | `{}` | Annotations for the Castopod data PVC |
| `serviceAccount.create` | bool | `false` | Create a dedicated ServiceAccount for Castopod pods |
| `serviceAccount.name` | string | `""` | Override ServiceAccount name |
| `serviceAccount.annotations` | map | `{}` | Annotations for the ServiceAccount |
| `automountServiceAccountToken` | bool | `false` | Mount Kubernetes API token into Castopod pods |
| `service.type` | string | `"ClusterIP"` | Kubernetes Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `service.port` | int | `80` | HTTP Service port |
| `service.annotations` | map | `{}` | Annotations attached to the Service |
| `ingress.enabled` | bool | `false` | Enable `networking.k8s.io/v1` Ingress |
| `ingress.ingressClassName` | string | `"traefik"` | Ingress class name |
| `ingress.annotations` | map | `{}` | Ingress annotations |
| `ingress.hosts` | list | `[]` | Ingress host/path rules (required when `ingress.enabled: true`) |
| `ingress.tls` | list | `[]` | Ingress TLS entries |
| `gatewayAPI.enabled` | bool | `true` | Enable Gateway API `HTTPRoute` resources |
| `gatewayAPI.httpRoutes` | list | `public` → `shared-gateway` (`podcast.example.com`) | HTTPRoute definitions (each requires `parentRefs`) |
| `probes.path` | string | `"/healthcheck"` | HTTP path checked by FrankenPHP health probes |
| `probes.startup` | map | `enabled: true`, `5s/5s/3s/30` | Startup probe timing configuration |
| `probes.liveness` | map | `enabled: true`, `0s/15s/5s/3` | Liveness probe timing configuration |
| `probes.readiness` | map | `enabled: true`, `0s/10s/5s/3` | Readiness probe timing configuration |
| `resources` | map | `250m/512Mi` req, `1000m/1Gi` lim | CPU/memory requests and limits for the `castopod` container |
| `podSecurityContext` | map | `33:33`, `fsGroup: 33`, `RuntimeDefault` | Pod security context for Castopod pods (`www-data`) |
| `securityContext` | map | `allowPrivilegeEscalation: false`, drop `ALL`, add `NET_BIND_SERVICE` | Container security context for Castopod containers |
| `backup.enabled` | bool | `false` | Enable scheduled S3 backup CronJob for the Castopod data volume |
| `backup.schedule` | string | `"0 3 * * *"` | Cron schedule for backups (UTC) |
| `backup.suspend` | bool | `false` | Suspend the backup CronJob without deleting it |
| `backup.concurrencyPolicy` | string | `"Forbid"` | CronJob concurrency policy (`Forbid`, `Replace`, `Allow`) |
| `backup.successfulJobsHistoryLimit` | int | `3` | Number of successful backup job records to retain |
| `backup.failedJobsHistoryLimit` | int | `3` | Number of failed backup job records to retain |
| `backup.backoffLimit` | int | `1` | Maximum retries per backup job |
| `backup.archivePrefix` | string | `"castopod"` | Filename prefix for backup archives |
| `backup.serviceAccount.create` | bool | `true` | Create a dedicated ServiceAccount for backup jobs |
| `backup.serviceAccount.name` | string | `""` | Existing ServiceAccount name when `create: false` |
| `backup.serviceAccount.annotations` | map | `{}` | Annotations for IRSA or workload identity |
| `backup.serviceAccount.automountServiceAccountToken` | bool | `false` | Mount Kubernetes API token into backup pods |
| `backup.images.archiver` | map | `docker.io/library/busybox:1.37` | Image used for tar/gzip archiving |
| `backup.images.uploader` | map | `docker.io/helmforge/mc:1.0.0` | Image used for S3 uploads (MinIO client) |
| `backup.resources` | map | `{}` | CPU/memory requests and limits for backup containers |
| `backup.s3.endpoint` | string | `""` | S3-compatible endpoint URL |
| `backup.s3.bucket` | string | `""` | Target S3 bucket name |
| `backup.s3.prefix` | string | `"castopod"` | Key prefix within the S3 bucket |
| `backup.s3.createBucketIfNotExists` | bool | `true` | Auto-create the S3 bucket if missing |
| `backup.s3.existingSecret` | string | `""` | Existing Secret containing S3 credentials |
| `backup.s3.existingSecretAccessKeyKey` | string | `"access-key"` | Key for the S3 access key in `existingSecret` |
| `backup.s3.existingSecretSecretKeyKey` | string | `"secret-key"` | Key for the S3 secret key in `existingSecret` |
| `backup.s3.accessKey` | string | `""` | Inline S3 access key (ignored when `existingSecret` is set) |
| `backup.s3.secretKey` | string | `""` | Inline S3 secret key (ignored when `existingSecret` is set) |
| `backup.s3.region` | string | `""` | AWS region for ambient workload identity |
| `backup.s3.credentialsFromPodIdentity` | bool | `false` | Use EKS Pod Identity or IRSA instead of static S3 credentials |
| `nodeSelector` | map | `{}` | Node labels required for pod scheduling |
| `tolerations` | list | `[]` | Tolerations for pod assignment to tainted nodes |
| `affinity` | map | `{}` | Affinity and anti-affinity scheduling rules |
| `topologySpreadConstraints` | list | `[]` | Pod distribution rules across failure domains |
| `priorityClassName` | string | `""` | PriorityClass assigned to pods |
| `terminationGracePeriodSeconds` | int | `30` | Seconds to wait before forcibly terminating pods |
| `podLabels` | map | `{}` | Extra labels for Castopod pods (must not override selector labels) |
| `podAnnotations` | map | `{}` | Extra annotations for Castopod pods |
| `extraVolumes` | list | `[]` | Additional volumes mounted into Castopod pods |
| `extraVolumeMounts` | list | `[]` | Additional volume mounts in the `castopod` container |
| `extraManifests` | list | `[]` | Additional arbitrary Kubernetes manifests deployed with the module |

## Recommended values

For production deployments, use HTTPS with a public `baseURL`, reference pre-created Kubernetes Secrets for `admin`, `analytics`, and `backup`, size media storage generously, and enable scheduled S3 backups:

```cue
values: {
	castopod: {
		baseURL: "https://podcast.example.com"
		admin: {
			username:       "owner"
			email:          "owner@example.com"
			existingSecret: "castopod-admin"
		}
	}
	analytics: {
		existingSecret: "castopod-analytics"
	}
	persistence: {
		enabled: true
		size:    "50Gi"
	}
	serviceAccount: {
		create: true
	}
	automountServiceAccountToken: false
	ingress: {
		enabled:          true
		ingressClassName: "traefik"
		annotations: {
			"cert-manager.io/cluster-issuer": "letsencrypt-prod"
		}
		hosts: [{
			host: "podcast.example.com"
		}]
		tls: [{
			hosts: ["podcast.example.com"]
			secretName: "castopod-tls"
		}]
	}
	backup: {
		enabled:  true
		schedule: "0 3 * * *"
		s3: {
			endpoint:       "https://s3.example.com"
			bucket:         "castopod-backups"
			existingSecret: "castopod-backup-s3"
		}
	}
}
```

## Additional Resources
- [Official Castopod Website](https://castopod.org/)
- [Official Castopod Repository](https://code.castopod.org/adaures/castopod)
- [Castopod Documentation](https://docs.castopod.org/)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 0.1.1 - 2026-12-28
- **Changed:** Upgraded Castopod container image from `1.15.7` to `1.15.8` (`docker.io/castopod/castopod:1.15.8`).

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Castopod module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| Castopod (`castopod`) | Deployment | 11 points | ✅ |
| MariaDB (`castopod-mariadb`) | StatefulSet | 12 points | ✅ |
| Redis / Valkey (`castopod-redis`) | StatefulSet | 13 points | ✅ |
