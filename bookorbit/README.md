# BookOrbit

## Description
[BookOrbit](https://bookorbit.app) is a self-hosted library management and reading platform for ebooks, PDFs, audiobooks, and comics, with built-in Kobo device sync, KOReader plugin support, optional Kokoro text-to-speech (TTS), and optional read-aloud audio alignment.

> [!NOTE]
> On first boot, BookOrbit requires `SETUP_BOOTSTRAP_TOKEN` (sent via the `x-setup-token` header on `/api/v1/auth/setup`) to create the initial administrator account. Replace all default placeholder secrets before exposing BookOrbit outside a private test cluster.

## Application Information
- **Module Version:** 0.1.1
- **Upstream Project:** [https://github.com/bookorbit/bookorbit](https://github.com/bookorbit/bookorbit)
- **Container Base:** [ghcr.io/bookorbit/bookorbit](https://github.com/bookorbit/bookorbit/pkgs/container/bookorbit) (`ghcr.io/bookorbit/bookorbit:3.14.0`), [docker.io/pgvector/pgvector](https://hub.docker.com/r/pgvector/pgvector) (`pgvector/pgvector:pg18-trixie`), [ghcr.io/remsky/kokoro-fastapi-cpu](https://github.com/remsky/Kokoro-FastAPI) (`ghcr.io/remsky/kokoro-fastapi-cpu:v0.11.0`), and [ghcr.io/bookorbit/bookorbit-read-aloud-worker](https://github.com/bookorbit/bookorbit) (`ghcr.io/bookorbit/bookorbit-read-aloud-worker:3.14.0`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **BookOrbit App (`appDep`, `appSvc`, `appPDB`):** Core NestJS API and Vue 3 SPA running `ghcr.io/bookorbit/bookorbit:3.14.0` on port `3000`, with a `wait-for-postgres` init container, `/api/v1/health` probes, read-only root filesystem, `fsGroupChangePolicy: OnRootMismatch`, and optional `PodDisruptionBudget`.
- **PostgreSQL (`pgSts`, `pgSvc`, `pgHls`, `pgSec`):** Dedicated standalone PostgreSQL 18 StatefulSet with `pgvector` (`pgvector/pgvector:pg18-trixie`), `volumeClaimTemplates` (`10Gi`), ClusterIP and headless services on port `5432`, `pg_isready` probes, and dedicated auth secret. Can be replaced with an external database via `database.mode: "external"`.
- **Kokoro TTS (`kokDep`, `kokSvc`):** Optional CPU text-to-speech FastAPI microservice (`ghcr.io/remsky/kokoro-fastapi-cpu:v0.11.0`) on port `8880`, reachable in-cluster at `http://<instance>-kokoro.<namespace>.svc.cluster.local:8880/v1`, with `/v1/audio/voices` probes.
- **Read-Aloud Worker (`raDep`, `raSvc`):** Optional STAlign read-aloud generation worker (`ghcr.io/bookorbit/bookorbit-read-aloud-worker:3.14.0`) on port `8787`, with a `wait-for-app` init container, read-only `/books` mount, shared `/data/read-aloud` subPath mount, and bearer-token health probes.
- **Application Config & Secrets (`appCM`, `secret`, `extSecret`):** Manages non-secret environment variables (`<name>-app-config`) and sensitive credentials (`<name>-app-secrets`), or delegates credential syncing to External Secrets Operator via `ExternalSecret`.
- **Persistent Storage (`booksPvc`, `dataPvc`):** PersistentVolumeClaims for the library root (`/books`, default `50Gi`) and app-managed data (`/data`, default `10Gi`, covers, book-bucket, and read-aloud jobs), with support for `existingClaim`.
- **Gateway API (`appRoute`):** Optional Gateway API `HTTPRoute` (`gateway.networking.k8s.io/v1`) routing traffic to `<name>-app` on port `3000`.
- **Backup (`backupCJ`, `backupCM`, `backupSA`, `backupSec`):** Optional scheduled PostgreSQL `pg_dump` CronJob uploading compressed backups to S3-compatible storage (supports static credentials or Pod Identity / IRSA) for both bundled and external databases.
- **ServiceAccount (`sa`):** Dedicated unprivileged Kubernetes ServiceAccount with `automountServiceAccountToken: false`.

## Prerequisites
- Kubernetes cluster v1.24+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- Gateway API controller (e.g. Envoy Gateway) if enabling `httpRoute`
- External Secrets Operator if enabling `externalSecrets`

## Install

To create an instance using default values:

```shell
timoni -n default apply bookorbit ./bookorbit
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	config: {
		APP_URL: "https://bookorbit.example.com"
	}
	postgresql: {
		auth: {
			password: "replace-with-strong-postgres-password"
		}
	}
	secrets: {
		POSTGRES_PASSWORD:       "replace-with-strong-postgres-password"
		JWT_SECRET:              "replace-with-long-random-secret"
		SETUP_BOOTSTRAP_TOKEN:   "replace-with-long-random-secret"
		READ_ALOUD_WORKER_TOKEN: "replace-with-random-hex-token"
	}
	httpRoute: {
		enabled:   true
		hostnames: ["bookorbit.example.com"]
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "evocloud-ns"
		}]
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply bookorbit ./bookorbit \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all created Kubernetes resources:

```shell
timoni -n default delete bookorbit
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `app.enabled` | bool | `true` | Deploy BookOrbit application Deployment and Service |
| `app.replicaCount` | int | `1` | Number of BookOrbit app replicas (keep `1` unless `/data` PVC is `ReadWriteMany`) |
| `app.image.repository` | string | `"ghcr.io/bookorbit/bookorbit"` | BookOrbit app container image repository |
| `app.image.tag` | string | `"3.14.0"` | BookOrbit app container image tag |
| `app.image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `app.service.type` | string | `"ClusterIP"` | Kubernetes Service type for BookOrbit app |
| `app.service.port` | int | `3000` | Cluster-facing Service port |
| `app.service.targetPort` | int | `3000` | Container HTTP port |
| `app.resources` | map | `100m/512Mi` req, `1000m/2Gi` lim | CPU/memory requests and limits for BookOrbit app pods |
| `app.healthCheck.enabled` | bool | `true` | Enable startup, liveness, and readiness probes |
| `app.healthCheck.path` | string | `"/api/v1/health"` | HTTP health check path |
| `app.healthCheck.initialDelaySeconds` | int | `20` | Liveness probe initial delay in seconds |
| `app.healthCheck.periodSeconds` | int | `30` | Liveness probe interval in seconds |
| `app.healthCheck.timeoutSeconds` | int | `5` | Probe timeout in seconds |
| `app.healthCheck.failureThreshold` | int | `3` | Consecutive failures before marking unhealthy |
| `app.podDisruptionBudget.enabled` | bool | `false` | Create a PodDisruptionBudget for BookOrbit app |
| `app.podDisruptionBudget.minAvailable` | int | `1` | Minimum available pods in the PDB |
| `database.mode` | string | `"auto"` | Database mode (`auto` or `external`) |
| `database.external.host` | string | `""` | External PostgreSQL hostname |
| `database.external.port` | int | `5432` | External PostgreSQL port |
| `database.external.user` | string | `"bookorbit"` | External PostgreSQL username |
| `database.external.password` | string | `""` | External PostgreSQL password |
| `database.external.database` | string | `"bookorbit"` | External PostgreSQL database name |
| `database.external.url` | string | `""` | Full external `DATABASE_URL` connection string |
| `database.external.existingSecret` | string | `""` | Existing Secret containing external PostgreSQL password |
| `database.external.existingSecretPasswordKey` | string | `"POSTGRES_PASSWORD"` | Key in existing Secret for external PostgreSQL password |
| `postgresql.enabled` | bool | `true` | Deploy bundled standalone PostgreSQL (`pgvector`) StatefulSet |
| `postgresql.auth.existingSecret` | string | `""` | Existing Secret containing `POSTGRES_PASSWORD` |
| `postgresql.auth.username` | string | `"bookorbit"` | PostgreSQL username |
| `postgresql.auth.password` | string | `"change-this-password"` | PostgreSQL password |
| `postgresql.auth.database` | string | `"bookorbit"` | PostgreSQL database name |
| `postgresql.primary.image.repository` | string | `"pgvector/pgvector"` | PostgreSQL container image repository |
| `postgresql.primary.image.tag` | string | `"pg18-trixie"` | PostgreSQL container image tag |
| `postgresql.primary.image.pullPolicy` | string | `"IfNotPresent"` | PostgreSQL image pull policy |
| `postgresql.primary.persistence.enabled` | bool | `true` | Enable persistent storage via StatefulSet `volumeClaimTemplates` |
| `postgresql.primary.persistence.size` | string | `"10Gi"` | Persistent Volume size for PostgreSQL |
| `postgresql.primary.persistence.accessModes` | list | `["ReadWriteOnce"]` | Access modes for PostgreSQL PVC |
| `postgresql.primary.persistence.storageClassName` | string | `""` | StorageClass override for PostgreSQL PVC |
| `postgresql.primary.resources` | map | `100m/256Mi` req, `1000m/1Gi` lim | CPU/memory requests and limits for PostgreSQL |
| `postgresql.healthCheck.enabled` | bool | `true` | Enable `pg_isready` startup, readiness, and liveness probes |
| `kokoro.enabled` | bool | `true` | Deploy Kokoro TTS microservice (`tts` compose profile) |
| `kokoro.replicaCount` | int | `1` | Number of Kokoro replicas |
| `kokoro.image.repository` | string | `"ghcr.io/remsky/kokoro-fastapi-cpu"` | Kokoro container image repository |
| `kokoro.image.tag` | string | `"v0.11.0"` | Kokoro container image tag |
| `kokoro.service.type` | string | `"ClusterIP"` | Kubernetes Service type for Kokoro |
| `kokoro.service.port` | int | `8880` | Kokoro Service port |
| `kokoro.resources` | map | `500m/1Gi` req, `2000m/4Gi` lim | CPU/memory requests and limits for Kokoro |
| `kokoro.healthCheck.path` | string | `"/v1/audio/voices"` | Kokoro HTTP health probe path |
| `readAloudWorker.enabled` | bool | `true` | Deploy Read-Aloud worker (`read-aloud` compose profile) |
| `readAloudWorker.replicaCount` | int | `1` | Number of Read-Aloud worker replicas |
| `readAloudWorker.image.repository` | string | `"ghcr.io/bookorbit/bookorbit-read-aloud-worker"` | Read-Aloud worker image repository |
| `readAloudWorker.image.tag` | string | `"3.14.0"` | Read-Aloud worker image tag |
| `readAloudWorker.service.port` | int | `8787` | Read-Aloud worker Service port |
| `readAloudWorker.config.libraryRoots` | string | `"/books"` | Comma-separated folders the worker can read books from |
| `readAloudWorker.config.ctcDevice` | string | `"auto"` | CTC alignment device (`auto`, `cpu`, `cuda`, `webgpu`) |
| `readAloudWorker.config.ctcDtype` | string | `"auto"` | CTC alignment dtype |
| `readAloudWorker.config.ctcBatchSize` | string | `""` | Optional CTC alignment batch size |
| `readAloudWorker.config.ctcServerUrl` | string | `""` | Optional remote CTC alignment server URL |
| `readAloudWorker.resources` | map | `500m/1Gi` req, `2000m/4Gi` lim | CPU/memory requests and limits for Read-Aloud worker |
| `config.APP_URL` | string | `"http://bookorbit.local"` | External/public URL used by emails and Kobo endpoints |
| `config.CLIENT_URL` | string | `""` | Optional frontend CORS origin (defaults to `APP_URL`) |
| `config.TZ` | string | `"UTC"` | Container timezone |
| `config.PUID` / `config.PGID` | int | `1000` / `1000` | Runtime UID/GID for app-managed data and Read-Aloud worker |
| `config.NODE_MAX_OLD_SPACE_SIZE` | string | `"auto"` | Node.js heap limit in MB or `"auto"` |
| `config.BOOK_DOCK_PATH` | string | `""` | Optional Book Dock path |
| `config.LIBRARY_BROWSE_ROOT` | string | `""` | Optional folder picker root (e.g. `"/books"`) |
| `config.DISABLE_LOCAL_AUTH` | bool | `false` | Disable username/password login when OIDC is configured |
| `config.READ_ALOUD_WORKER_URL` | string | `""` | Override worker URL (auto-wired to cluster Service when enabled) |
| `config.READ_ALOUD_MAX_OUTPUT_BYTES` | string | `"21474836480"` | Max read-aloud output size in bytes (20 GiB) |
| `secrets.existingSecret` | string | `""` | Existing Secret containing app credentials (skips `#AppSecret`) |
| `secrets.POSTGRES_PASSWORD` | string | `"change-this-password"` | Database password |
| `secrets.JWT_SECRET` | string | `"change-this-to-a-long-random-secret"` | JWT signing secret |
| `secrets.SETUP_BOOTSTRAP_TOKEN` | string | `"change-this-to-a-long-random-secret"` | Initial `/auth/setup` bootstrap token |
| `secrets.DATABASE_URL` | string | `""` | Optional full Postgres connection URI |
| `secrets.READ_ALOUD_WORKER_TOKEN` | string | `"change-this-read-aloud-token"` | Shared bearer token between app and Read-Aloud worker |
| `secrets.READ_ALOUD_CTC_SERVER_API_KEY` | string | `""` | Optional remote CTC server API key |
| `secrets.EMAIL_ENCRYPTION_KEY` | string | `""` | Optional 32-byte hex key for SMTP credentials |
| `secrets.BOOK_REQUEST_ENCRYPTION_KEY` | string | `""` | Optional 32-byte hex key for download-client/indexer credentials |
| `secrets.AI_ENCRYPTION_KEY` | string | `""` | Optional 32-byte hex key for AI provider keys |
| `storage.books.existingClaim` | string | `""` | Pre-existing PVC name for `/books` |
| `storage.books.size` | string | `"50Gi"` | PVC size for `/books` |
| `storage.books.accessModes` | list | `["ReadWriteOnce"]` | Access modes for `/books` (`ReadWriteMany` recommended with Read-Aloud worker) |
| `storage.books.storageClassName` | string | `""` | StorageClass override for `/books` PVC |
| `storage.data.existingClaim` | string | `""` | Pre-existing PVC name for `/data` |
| `storage.data.size` | string | `"10Gi"` | PVC size for `/data` |
| `storage.data.accessModes` | list | `["ReadWriteOnce"]` | Access modes for `/data` (`ReadWriteMany` recommended with Read-Aloud worker) |
| `storage.data.storageClassName` | string | `""` | StorageClass override for `/data` PVC |
| `securityContext` | map | `readOnlyRootFilesystem: true`, `allowPrivilegeEscalation: false` | Container security context for BookOrbit app |
| `httpRoute.enabled` | bool | `false` | Enable Gateway API `HTTPRoute` resource |
| `httpRoute.annotations` | map | `{}` | Annotations for the `HTTPRoute` |
| `httpRoute.parentRefs` | list | `[{name: "shared-gtw", namespace: "evocloud-ns"}]` | Target Gateway references |
| `httpRoute.hostnames` | list | `["bookorbit.local"]` | Hostnames matched by the `HTTPRoute` |
| `httpRoute.rules` | list | `PathPrefix /` | HTTPRoute path matching rules |
| `externalSecrets.enabled` | bool | `false` | Enable External Secrets Operator `ExternalSecret` resource |
| `externalSecrets.apiVersion` | string | `"external-secrets.io/v1"` | ExternalSecret API version |
| `externalSecrets.refreshInterval` | string | `"1h"` | Secret refresh interval |
| `externalSecrets.secretStoreRef` | map | `kind: "ClusterSecretStore"` | SecretStore / ClusterSecretStore reference |
| `externalSecrets.data` | list | `[]` | Key mappings synced into `secrets.existingSecret` |
| `backup.enabled` | bool | `false` | Enable scheduled PostgreSQL `pg_dump` backup CronJob to S3 |
| `backup.schedule` | string | `"0 3 * * *"` | Cron schedule for PostgreSQL backups |
| `backup.s3.endpoint` | string | `""` | S3-compatible endpoint URL |
| `backup.s3.region` | string | `"us-east-1"` | S3 region |
| `backup.s3.bucket` | string | `""` | S3 bucket name |
| `backup.s3.existingSecret` | string | `""` | Existing Secret containing S3 credentials |
| `backup.s3.credentialsFromPodIdentity` | bool | `false` | Use EKS Pod Identity or IRSA instead of static S3 credentials |
| `nodeSelector` | map | `{}` | Node labels required for pod scheduling |
| `tolerations` | list | `[]` | Tolerations for pod assignment to tainted nodes |
| `affinity` | map | unset | Affinity and anti-affinity scheduling rules |
| `imagePullSecrets` | list | `[]` | Secrets for authenticating against private container registries |
| `extraEnv` | list | `[]` | Additional environment variables applied to BookOrbit app |
| `extraVolumes` | list | `[]` | Additional volumes mounted into BookOrbit app and Read-Aloud worker |
| `extraVolumeMounts` | list | `[]` | Additional volume mounts in BookOrbit app and Read-Aloud worker |

## Recommended values

For production deployments, delegate credentials to `externalSecrets` (or provide an external database), enable Gateway API `httpRoute`, use `ReadWriteMany` storage when running `readAloudWorker`, and enable scheduled PostgreSQL S3 backups:

```cue
values: {
	config: {
		APP_URL: "https://bookorbit.example.com"
	}
	secrets: {
		existingSecret: "bookorbit-credentials"
	}
	externalSecrets: {
		enabled: true
		secretStoreRef: {
			name: "cluster-secret-store"
			kind: "ClusterSecretStore"
		}
		data: [
			{secretKey: "POSTGRES_PASSWORD", remoteRef: {key: "bookorbit/prod", property: "postgres_password"}},
			{secretKey: "JWT_SECRET", remoteRef: {key: "bookorbit/prod", property: "jwt_secret"}},
			{secretKey: "SETUP_BOOTSTRAP_TOKEN", remoteRef: {key: "bookorbit/prod", property: "setup_bootstrap_token"}},
			{secretKey: "READ_ALOUD_WORKER_TOKEN", remoteRef: {key: "bookorbit/prod", property: "read_aloud_worker_token"}},
		]
	}
	httpRoute: {
		enabled:   true
		hostnames: ["bookorbit.example.com"]
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "evocloud-ns"
		}]
	}
	backup: {
		enabled: true
		s3: {
			endpoint:       "https://s3.amazonaws.com"
			region:         "us-east-1"
			bucket:         "bookorbit-backups"
			existingSecret: "bookorbit-backup-s3"
		}
	}
}
```

## Additional Resources
- [Official BookOrbit Website](https://bookorbit.app)
- [Official BookOrbit Repository](https://github.com/bookorbit/bookorbit)
- [BookOrbit Environment Reference](https://github.com/bookorbit/bookorbit/blob/main/.env.example)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 0.1.1 - 2026-12-28
- **Changed:** Pinned BookOrbit app and Read-Aloud worker container images from `latest` to `3.14.0` (`ghcr.io/bookorbit/bookorbit:3.14.0`, `ghcr.io/bookorbit/bookorbit-read-aloud-worker:3.14.0`).
- **Changed:** Upgraded Kokoro TTS sidecar image from `v0.10.0` to `v0.11.0` (`ghcr.io/remsky/kokoro-fastapi-cpu:v0.11.0`).

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the BookOrbit module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| BookOrbit App (`bookorbit-app`) | Deployment | 12 points | ✅ |
| PostgreSQL (`bookorbit-postgresql`) | StatefulSet | 12 points | ✅ |
| Kokoro TTS (`bookorbit-kokoro`) | Deployment | 10 points | ⚠️ |
| Read-Aloud Worker (`bookorbit-read-aloud-worker`) | Deployment | 12 points | ✅ |
