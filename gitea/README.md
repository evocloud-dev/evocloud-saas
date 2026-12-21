# Gitea

## Description
[Gitea](https://gitea.com/) is a lightweight, self-hosted Git service written in Go providing repository hosting, code review, issue tracking, Git LFS, CI/CD Actions, and package registries. This Timoni module mirrors the HelmForge Gitea Helm chart with rootless container defaults, multi-database support (SQLite, PostgreSQL, MySQL, or external database), SSH access, Gateway API routing, External Secrets integration, and S3-compatible backups.

> [!NOTE]
> By default, Gitea runs with an embedded **SQLite** database (`database.mode: "auto"`). For production or multi-user workloads, enable the bundled **PostgreSQL** (`postgresql.enabled: true`) or **MySQL** (`mysql.enabled: true`) StatefulSet, or point `database.external` to a managed database instance.

## Application Information
- **Version:** 28.4.0
- **Upstream Project:** [https://github.com/go-gitea/gitea](https://github.com/go-gitea/gitea)
- **Container Base:** [docker.io/gitea/gitea](https://hub.docker.com/r/gitea/gitea) (`docker.io/gitea/gitea:28.4.0-rootless`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **Gitea (`deploy`):** Single-replica `Recreate` Deployment running the rootless Gitea image (`UID/GID 1000`) on HTTP (`3000`) and built-in SSH (`2222`), with optional `volume-permissions` and `wait-for-db` initContainers, HTTP `/api/healthz` startup/liveness/readiness probes, and Pod Security `restricted`-compatible defaults.
- **HTTP & SSH Services (`httpSvc`, `sshSvc`):** Separate Kubernetes Services exposing HTTP (`3000`) and optional SSH (`2222`), supporting `ClusterIP`, `NodePort` (with explicit `nodePort`), `LoadBalancer`, dual-stack `ipFamilyPolicy`/`ipFamilies`, and per-service annotations.
- **Persistent Storage (`pvc`):** PersistentVolumeClaim (`10Gi`, `ReadWriteOnce`) mounted at `/var/lib/gitea` (`subPath: data`) and `/etc/gitea` (`subPath: config`), or an existing claim via `persistence.existingClaim`.
- **Bundled PostgreSQL (`postgresql*`):** Optional companion `StatefulSet` (`docker.io/library/postgres:18.7-trixie`, UID/GID `999`, `8Gi` PVC), headless and ClusterIP `Service`s, `ConfigMap`s (`postgresql.conf`, `pg_hba.conf`, `01-init-users.sh`), and `Secret` (`<name>-postgresql-auth`) when `postgresql.enabled: true`.
- **Bundled MySQL (`mysql*`):** Optional companion `StatefulSet` (`docker.io/library/mysql:26.10.0`, UID/GID `999`, `8Gi` PVC), headless and ClusterIP `Service`s, `ConfigMap`s (`my.cnf`, `00-bootstrap-users.sh`), and `Secret` (`<name>-mysql-auth`) when `mysql.enabled: true`.
- **CloudNativePG (`cnpgCluster`, `cnpgSecret`):** Optional `postgresql.cnpg.io/v1` `Cluster` (`ghcr.io/cloudnative-pg/postgresql:18.0`, default 3 HA instances, optional WAL storage and `PodMonitor`) and `kubernetes.io/basic-auth` Secret when `cloudnativePG.enabled: true`.
- **Valkey (`valkey*`):** Optional Valkey (`docker.io/valkey/valkey:8.1-alpine`, UID/GID `999`) cache/session/queue `StatefulSet`, headless and ClusterIP `Service`s, ACL auth `Secret`, and optional `redis_exporter` Prometheus sidecar when `valkey.enabled: true` (automatically wires `GITEA__cache__*`, `GITEA__session__*`, and `GITEA__queue__*`).
- **Secrets (`databaseSecret`, `adminSecret`, `gpgSecret`, `metricsSecret`, `backupS3Secret`, `backupDbSecret`):** Managed `Opaque` Secrets using `stringData` for database credentials, admin bootstrap credentials, GPG commit signing keys, metrics bearer token, S3 backup keys, and backup database password overrides.
- **Gateway API (`httpRoute`, `tcpRoute`, `backendTLSPolicy`, `clientSettingsPolicy`):** Optional `gateway.networking.k8s.io/v1` `HTTPRoute` (HTTP), `TCPRoute` (SSH), `BackendTLSPolicy`, and NGINX Gateway Fabric `ClientSettingsPolicy`.
- **Observability & Resilience (`serviceMonitor`, `pdb`):** Optional `monitoring.coreos.com/v1` `ServiceMonitor` (with optional Bearer token auth) and `policy/v1` `PodDisruptionBudget`.
- **External Secrets (`externalSecret`):** Optional External Secrets Operator `ExternalSecret` (`external-secrets.io/v1`) for syncing admin credentials, with a built-in drift guard requiring `admin.existingSecret`.
- **Backup (`backupCm`, `backupCronJob`, `backupSa`):** Optional database-aware `CronJob` (SQLite tar archive, `pg_dump`, or `mysqldump`) uploading to S3-compatible storage via `mc`, paired with a scripts `ConfigMap` and dedicated `ServiceAccount` for workload identity.
- **ServiceAccount (`sa`):** Optional dedicated Kubernetes ServiceAccount with `automountServiceAccountToken: false`.

## Prerequisites
- Kubernetes cluster v1.26+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- Optional: Gateway API controller (e.g. Envoy Gateway) for external HTTP access
- Optional: External Secrets Operator when `externalSecrets.enabled: true`

## Install

To create an instance using default values:

```shell
timoni -n default apply gitea ./gitea
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	gitea: {
		appName:             "Company Git"
		rootUrl:             "https://git.example.com/"
		sshDomain:           "git.example.com"
		disableRegistration: true
	}
	postgresql: {
		enabled: true
		auth: {
			database: "gitea"
			username: "gitea"
			password: "change-me-db-password"
		}
	}
	gateway: {
		enabled: true
		parentRefs: [{
			name:      "gateway"
			namespace: "gateway-system"
		}]
		hostnames: ["git.example.com"]
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply gitea ./gitea \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove its Kubernetes resources:

```shell
timoni -n default delete gitea
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `global` | map | `{}` | Global values forwarded to dependencies |
| `commonAnnotations` | map | `{}` | Annotations applied to every resource rendered by the module |
| `nameOverride` | string | `""` | Override the app name |
| `fullnameOverride` | string | `""` | Override the complete resource name prefix |
| `replicaCount` | int | `1` | Number of Gitea replicas (must be `1` with SQLite) |
| `strategy.type` | string | `"Recreate"` | Deployment update strategy (`Recreate` or `RollingUpdate`) |
| `podAnnotations` | map | `{}` | Additional annotations for the Gitea Pod |
| `imagePullSecrets` | list | `[]` | Registry credentials for pulling container images |
| `image.repository` | string | `"docker.io/gitea/gitea"` | Gitea container image repository |
| `image.tag` | string | `"28.4.0-rootless"` | Gitea container image tag |
| `image.digest` | string | `""` | Optional immutable image digest |
| `image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy (`Always`, `IfNotPresent`, `Never`) |
| `gitea.appName` | string | `"Gitea: Git with a cup of tea"` | Application display name |
| `gitea.runMode` | string | `"prod"` | Run mode (`prod`, `dev`, `test`) |
| `gitea.rootUrl` | string | `""` | Public root URL (e.g. `https://git.example.com/`) |
| `gitea.sshDomain` | string | `""` | SSH domain shown in clone URLs (defaults to `localhost` in env if empty) |
| `gitea.sshPort` | int | `2222` | Built-in SSH listen port inside the rootless container |
| `gitea.lfsEnabled` | bool | `true` | Enable Git LFS server |
| `gitea.disableRegistration` | bool | `false` | Disable user self-registration |
| `gitea.requireSignIn` | bool | `false` | Require sign-in to view any page |
| `gitea.extraEnv` | list | `[]` | Extra environment variables in `GITEA__SECTION__KEY` format |
| `gitea.envFrom` | list | `[]` | Extra `envFrom` ConfigMap/Secret sources for the Gitea container |
| `gitea.config` | map | `{}` | Arbitrary `app.ini` section/key overrides mapped to `GITEA__<section>__<key>` |
| `gitea.metrics` | map | `enabled: false` | Prometheus metrics endpoint, optional bearer token, and `ServiceMonitor` |
| `gitea.gpg` | map | `enabled: false` | GPG commit signing key Secret (`gpgHome`, `privateKey`, or `existingSecret`) |
| `gitea.ldap` | list | `[]` | LDAP / Active Directory auth sources provisioned via `configure-gitea` initContainer |
| `gitea.oauth` | list | `[]` | OAuth2 / OIDC auth sources provisioned via `configure-gitea` initContainer |
| `admin.username` | string | `""` | Admin username for bootstrap |
| `admin.password` | string | `""` | Admin password (ignored when `admin.existingSecret` is set) |
| `admin.email` | string | `""` | Admin email address |
| `admin.existingSecret` | string | `""` | Existing Secret with keys `admin-username`, `admin-password`, `admin-email` |
| `database.mode` | string | `"auto"` | Database selection mode (`auto`, `sqlite`, `external`, `cloudnativepg`, `postgresql`, `mysql`) |
| `database.sqlite.file` | string | `"/var/lib/gitea/data/gitea.db"` | SQLite database file path inside the data volume |
| `database.external.vendor` | string | `"postgres"` | External database vendor (`postgres` or `mysql`) |
| `database.external.host` | string | `""` | External database hostname |
| `database.external.port` | string \| int | `""` | External database port (auto-detected from vendor if empty) |
| `database.external.name` | string | `"gitea"` | External database name |
| `database.external.username` | string | `"gitea"` | External database username |
| `database.external.password` | string | `""` | External database password (ignored when `existingSecret` is set) |
| `database.external.existingSecret` | string | `""` | Existing Secret containing the external database password |
| `database.external.existingSecretPasswordKey` | string | `"database-password"` | Key in `database.external.existingSecret` |
| `postgresql.enabled` | bool | `false` | Deploy the bundled PostgreSQL StatefulSet and Services |
| `postgresql.architecture` | string | `"standalone"` | PostgreSQL architecture (`standalone` or `replication`) |
| `postgresql.image` | map | `docker.io/library/postgres:18.7-trixie` | PostgreSQL container image (`repository`, `tag`, `pullPolicy`) |
| `postgresql.auth` | map | `database: "gitea"`, `username: "gitea"` | PostgreSQL database name, username, password, and `postgresPassword` |
| `postgresql.podSecurityContext` | map | `fsGroup: 999`, `OnRootMismatch`, `RuntimeDefault` | Pod security context for PostgreSQL |
| `postgresql.securityContext` | map | non-root `999:999`, no priv esc, drop `ALL` | Container security context for PostgreSQL |
| `postgresql.primary.persistence` | map | `enabled: true`, `size: "8Gi"` | PostgreSQL StatefulSet volumeClaimTemplate settings |
| `postgresql.primary.resources` | map | `250m/512Mi` req, `500m/1Gi` lim | CPU/memory requests and limits for PostgreSQL |
| `mysql.enabled` | bool | `false` | Deploy the bundled MySQL StatefulSet and Services |
| `mysql.architecture` | string | `"standalone"` | MySQL architecture (`standalone` or `replication`) |
| `mysql.image` | map | `docker.io/library/mysql:26.10.0` | MySQL container image (`repository`, `tag`, `pullPolicy`) |
| `mysql.auth` | map | `database: "gitea"`, `username: "gitea"` | MySQL database name, username, password, `rootPassword`, `replicationPassword` |
| `mysql.podSecurityContext` | map | `fsGroup: 999`, `OnRootMismatch`, `RuntimeDefault` | Pod security context for MySQL |
| `mysql.securityContext` | map | non-root `999:999`, no priv esc, drop `ALL` | Container security context for MySQL |
| `mysql.primary.persistence` | map | `enabled: true`, `size: "8Gi"` | MySQL StatefulSet volumeClaimTemplate settings |
| `mysql.primary.resources` | map | `250m/512Mi` req, `500m/1Gi` lim | CPU/memory requests and limits for MySQL |
| `persistence.enabled` | bool | `true` | Enable persistent storage for `/var/lib/gitea` and `/etc/gitea` |
| `persistence.storageClass` | string | `""` | StorageClass (`""` uses cluster default) |
| `persistence.accessMode` | string | `"ReadWriteOnce"` | PVC access mode |
| `persistence.size` | string | `"10Gi"` | Requested PVC storage capacity |
| `persistence.existingClaim` | string | `""` | Existing PVC name (skips PVC creation when set) |
| `persistence.annotations` | map | `{}` | Additional PVC annotations |
| `resources` | map | `250m/256Mi` req, `1/1Gi` lim | CPU/memory requests and limits for the Gitea container |
| `podSecurityContext` | map | non-root `1000:1000`, `OnRootMismatch`, `RuntimeDefault` | Pod identity, volume ownership, and seccomp profile |
| `securityContext` | map | non-root `1000:1000`, no priv esc, drop `ALL` | Container security context for Gitea |
| `volumePermissions.enabled` | bool | `false` | Run a root `busybox` initContainer to `chown` the data volume to `1000:1000` |
| `startupProbe` / `livenessProbe` / `readinessProbe` | map | enabled, `/api/healthz` | HTTP probe configuration for Gitea |
| `containerPorts.http` | int | `3000` | HTTP listener port used by Gitea |
| `service.http` | map | `ClusterIP`, port `3000` | HTTP Service type, port, annotations, `ipFamilyPolicy`, `ipFamilies` |
| `service.ssh` | map | enabled, `ClusterIP`, port `2222` | SSH Service toggle, type, port, `nodePort`, annotations, `ipFamilyPolicy`, `ipFamilies` |
| `gateway.enabled` | bool | `false` | Render Gateway API `HTTPRoute` for Gitea HTTP |
| `gateway.annotations` | map | `{}` | HTTPRoute annotations |
| `gateway.parentRefs` | list | `[{name: "gateway", namespace: "gateway-system"}]` | Gateway API `parentRefs` |
| `gateway.hostnames` | list | `["git.example.com"]` | HTTPRoute hostnames |
| `gateway.path` / `gateway.pathType` | string | `"/"`, `"PathPrefix"` | Default HTTPRoute match when `gateway.rules` is empty |
| `gateway.rules` | list | `PathPrefix` `/` rule | Custom Gateway API `HTTPRoute` rules |
| `gateway.tcpRoute` | map | `enabled: false` | Optional Gateway API `TCPRoute` for SSH traffic |
| `gateway.backendTLSPolicy` | map | `enabled: false` | Optional Gateway API `BackendTLSPolicy` for encrypted backend traffic |
| `gateway.clientSettingsPolicy` | map | `enabled: false` | Optional NGINX Gateway Fabric `ClientSettingsPolicy` |
| `valkey.enabled` | bool | `false` | Deploy Valkey cache/session/queue backend (`docker.io/valkey/valkey:8.1-alpine`) |
| `cloudnativePG.enabled` | bool | `false` | Provision a CloudNativePG `Cluster` (`ghcr.io/cloudnative-pg/postgresql:18.0`) |
| `podDisruptionBudget.enabled` | bool | `false` | Render a `policy/v1` `PodDisruptionBudget` (`minAvailable` / `maxUnavailable`) |
| `clusterDomain` | string | `"cluster.local"` | Cluster DNS domain for internal service addresses |
| `serviceAccount.create` | bool | `false` | Create a dedicated ServiceAccount |
| `serviceAccount.name` | string | `""` | Existing account name or custom created name |
| `serviceAccount.annotations` | map | `{}` | ServiceAccount annotations |
| `serviceAccount.automountServiceAccountToken` | bool | `false` | Mount Kubernetes API token into Gitea Pods |
| `backup.enabled` | bool | `false` | Enable scheduled S3 backups (`CronJob` + scripts `ConfigMap`) |
| `backup.schedule` | string | `"0 3 * * *"` | Cron schedule for backups |
| `backup.s3` | map | `prefix: "gitea"`, `createBucketIfNotExists: true` | S3 endpoint, bucket, prefix, credentials, or `existingSecret` |
| `backup.serviceAccount` | map | `create: true`, `automountServiceAccountToken: true` | Dedicated backup ServiceAccount for workload identity |
| `externalSecrets.enabled` | bool | `false` | Render `ExternalSecret` for admin credentials (requires `admin.existingSecret`) |
| `externalSecrets.secretStoreRef` | map | `kind: "SecretStore"` | SecretStore reference (`name`, `kind`) |
| `externalSecrets.data` | list | `[]` | Remote secret key mappings |
| `nodeSelector` | map | `{}` | Node selection labels |
| `tolerations` | list | `[]` | Pod tolerations |
| `affinity` | map | `{}` | Pod affinity and anti-affinity rules |
| `extraManifests` | list | `[]` | Additional Kubernetes manifests to deploy |

## Recommended values

For production deployments, use PostgreSQL (or an external managed database), supply secrets via External Secrets Operator (or pre-created Kubernetes Secrets), configure TLS via Gateway API, and enable scheduled S3 backups:

```cue
package main

values: {
	gitea: {
		appName:             "Company Git"
		runMode:             "prod"
		rootUrl:             "https://git.example.com/"
		sshDomain:           "git.example.com"
		sshPort:             2222
		lfsEnabled:          true
		disableRegistration: true
		requireSignIn:       true
	}
	admin: {
		existingSecret: "gitea-admin"
	}
	externalSecrets: {
		enabled: true
		secretStoreRef: {
			name: "cluster-secret-store"
			kind: "ClusterSecretStore"
		}
		data: [
			{secretKey: "admin-username", remoteRef: {key: "gitea/admin", property: "username"}},
			{secretKey: "admin-password", remoteRef: {key: "gitea/admin", property: "password"}},
			{secretKey: "admin-email", remoteRef: {key: "gitea/admin", property: "email"}},
		]
	}
	postgresql: {
		enabled: true
		auth: {
			database: "gitea"
			username: "gitea"
			password: "strong-db-password"
		}
		primary: {
			persistence: {
				enabled: true
				size:    "20Gi"
			}
		}
	}
	persistence: {
		enabled: true
		size:    "50Gi"
	}
	serviceAccount: {
		create:                       true
		automountServiceAccountToken: false
	}
	service: {
		ssh: {
			enabled:  true
			type:     "NodePort"
			nodePort: 30022
		}
	}
	gateway: {
		enabled: true
		parentRefs: [{
			name:      "gateway"
			namespace: "gateway-system"
		}]
		hostnames: ["git.example.com"]
	}
	backup: {
		enabled:       true
		schedule:      "0 2 * * *"
		archivePrefix: "gitea-prod"
		s3: {
			endpoint:       "https://s3.amazonaws.com"
			bucket:         "company-backups"
			prefix:         "gitea"
			existingSecret: "gitea-s3-credentials"
		}
	}
}
```

## Additional Resources
- [Official Gitea Website](https://gitea.com/)
- [Official Gitea Repository](https://github.com/go-gitea/gitea)
- [Gitea Documentation](https://docs.gitea.com/)
- [HelmForge Gitea Chart](https://github.com/helmforgedev/charts/tree/main/charts/gitea)
- [Timoni Documentation](https://timoni.sh)

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Gitea module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| Gitea (`gitea`) | Deployment | 11 points | ✅ |
| PostgreSQL (`gitea-postgresql`) | StatefulSet | 13 points | ✅ |
| Valkey (`gitea-valkey`) | StatefulSet | 13 points | ✅ |
