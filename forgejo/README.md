# Forgejo

## Description
[Forgejo](https://forgejo.org/) is a self-hosted, community-managed lightweight software forge written in Go. It provides Git repository hosting, pull requests, code review, issue tracking, wikis, package registries, and CI/CD via Forgejo Actions.

> [!NOTE]
> By default, the module creates an admin account (`gitea_admin`) backed by the `<instance>-admin` Secret. If `gitea.admin.password` is not explicitly set, a deterministic 30-character password is generated automatically. Retrieve it with:
> `kubectl get secret <instance>-admin -n <namespace> -o jsonpath='{.data.password}' | base64 -d; echo`

## Application Information
- **Version:** 17.0.5
- **Upstream Project:** [https://codeberg.org/forgejo/forgejo](https://codeberg.org/forgejo/forgejo)
- **Container Base:** [code.forgejo.org/forgejo/forgejo](https://code.forgejo.org/forgejo/-/packages/container/forgejo/versions) (`code.forgejo.org/forgejo/forgejo:17.0.5-rootless`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **Forgejo Workload (`deploy`):** Primary Deployment running `code.forgejo.org/forgejo/forgejo:17.0.5-rootless` on HTTP port `3000` and SSH port `2222`, with init containers (`init-directories`, `init-app-ini`, optional `configure-gpg` / `configure-ssh-signing`, `configure-gitea`) for directory setup, `app.ini` generation, database migrations, admin/LDAP/OAuth provisioning, and HTTP/TCP health probes.
- **HTTP & SSH Services (`httpSvc`, `sshSvc`):** ClusterIP Services exposing web/API traffic (`<instance>-http`, port `3000`) and Git-over-SSH traffic (`<instance>-ssh`, port `22` → `2222`).
- **Configuration & Init Secrets (`inlineConfigSecret`, `configSecret`, `initSecret`):** Manages rendered `app.ini` sections (`<instance>-inline-config`), `config_environment.sh` (`<instance>`), and initialization/provisioning scripts (`<instance>-init`).
- **Admin & Signing Secrets (`adminSecret`, `gpgSecret`, `sshSigningSecret`):** Stores admin user credentials (`<instance>-admin`) and optional GPG or SSH commit-signing private keys (mutually exclusive when `signing.enabled: true`).
- **Persistent Storage (`pvc`):** PersistentVolumeClaim (`gitea-shared-storage`, `10Gi` `ReadWriteOnce` by default, or `ReadWriteMany` when `replicaCount > 1`) mounted at `/data` for repositories, SQLite database, and configuration (falls back to `emptyDir` when `persistence.enabled: false`).
- **CloudNativePG (`cnpgCluster`, `cnpgUserSecret`, `cnpgUrlsSecret`):** Optional CloudNativePG `Cluster` (`postgresql.cnpg.io/v1`) with dedicated WAL storage, basic-auth credentials secret, and connection URLs secret (`cnpg.main.enabled: false` by default).
- **Standalone PostgreSQL (`postgresqlSts`, `postgresqlSvc`, `postgresqlHeadlessSvc`, `postgresqlSecret`):** Optional standalone PostgreSQL 17 StatefulSet with persistent storage, headless & ClusterIP services, and automated auth secret (`postgresql.enabled: false` by default).
- **Valkey / Redis (`redisSts`, `redisSvc`, `redisHeadlessSvc`, `redisSecret`):** Optional standalone Valkey/Redis StatefulSet with persistent storage, headless & ClusterIP services, and password authentication for Forgejo queue, cache, and sessions (`redis.enabled: false` by default).
- **Gateway API (`httpRoute`, `tcpRoute`):** Optional Gateway API `HTTPRoute` (`gateway.networking.k8s.io/v1`) for HTTP/HTTPS traffic and `TCPRoute` (`gateway.networking.k8s.io/v1alpha2`) for Git-over-SSH traffic.
- **OpenShift Route (`route`):** Optional OpenShift/OKD `Route` (`route.openshift.io/v1`) with edge TLS termination.
- **PodDisruptionBudget (`pdb`):** Optional `PodDisruptionBudget` (`policy/v1`) when `podDisruptionBudget` is configured.
- **Monitoring (`serviceMonitor`):** Optional Prometheus Operator `ServiceMonitor` (`monitoring.coreos.com/v1`) scraping the `http` endpoint when `gitea.metrics.serviceMonitor.enabled: true`.
- **ServiceAccount (`sa`):** Dedicated unprivileged Kubernetes ServiceAccount with `automountServiceAccountToken: false`.
- **Test Job (`test-http-connection`):** Optional Timoni test Job (`busybox:latest`) verifying HTTP connectivity to `<instance>-http`.

## Prerequisites
- Kubernetes cluster v1.20+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- Gateway API controller (e.g. Envoy Gateway, Contour, Cilium) if using `httpRoute` / `tcpRoute`
- [CloudNativePG operator](https://cloudnative-pg.io/) installed in the cluster if enabling `cnpg.main.enabled: true`

## Install

> [!NOTE]
> **Database & Cache configuration:** By default, Forgejo uses built-in **SQLite** and in-memory `cache`/`session`/`queue`.
> - **Bundled CloudNativePG or PostgreSQL:** Set `cnpg.main.enabled: true` *(requires CNPG operator)* **or** `postgresql.enabled: true` *(mutually exclusive)*, and set `gitea.config.database.DB_TYPE: "postgres"`. `HOST`, `NAME`, `USER`, and `FORGEJO__DATABASE__PASSWD` are auto-wired.
> - **Bundled Valkey/Redis:** Set `redis.enabled: true` along with `gitea.config.queue.TYPE: "redis"`, `gitea.config.cache.ADAPTER: "redis"`, and `gitea.config.session.PROVIDER: "redis"`. Connection URLs and auth are auto-wired.
> - **External DB or Redis/Valkey:** Leave `cnpg.main.enabled`, `postgresql.enabled`, and `redis.enabled` set to `false` and configure `gitea.config.database`, `queue`, `cache`, and `session` (plus `gitea.additionalConfigFromEnvs` for secrets) directly.

To create an instance using default values:

```shell
timoni -n default apply forgejo ./forgejo
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	httpRoute: {
		enabled:   true
		hostnames: ["git.example.com"]
		parentRefs: [{
			name:      "contour"
			namespace: "projectcontour"
		}]
	}
	gitea: {
		admin: {
			username: "forgejo_admin"
			password: "change-me-strong-admin-password"
			email:    "admin@example.com"
		}
		config: {
			APP_NAME: "Forgejo"
			database: {
				DB_TYPE: "postgres"
				HOST:    "postgres.default.svc.cluster.local:5432"
				NAME:    "forgejo"
				USER:    "forgejo"
				PASSWD:  "change-me-db-password"
			}
		}
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply forgejo ./forgejo \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all created Kubernetes resources:

```shell
timoni -n default delete forgejo
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `global.imageRegistry` | string | `""` | Global container image registry override |
| `global.imagePullSecrets` | list | `[]` | Global image pull secret names appended to `imagePullSecrets` |
| `global.storageClass` | string | `""` | Global StorageClass override for PVCs |
| `global.hostAliases` | list | `[]` | Additional `/etc/hosts` entries injected into pods |
| `namespaceOverride` | string | `""` | Override the target namespace for generated resources |
| `nameOverride` | string | `""` | Override the application name label (`forgejo`) |
| `fullnameOverride` | string | `""` | Override the full resource name prefix |
| `clusterDomain` | string | `"cluster.local"` | Kubernetes cluster DNS domain |
| `strategy.type` | string | `"Recreate"` | Deployment update strategy (`Recreate` or `RollingUpdate`) |
| `strategy.rollingUpdate.maxSurge` | string/int | `"100%"` | Max surge when `strategy.type` is `RollingUpdate` |
| `strategy.rollingUpdate.maxUnavailable` | string/int | `0` | Max unavailable when `strategy.type` is `RollingUpdate` |
| `image.registry` | string | `"code.forgejo.org"` | Forgejo container image registry |
| `image.repository` | string | `"forgejo/forgejo"` | Forgejo container image repository |
| `image.tag` | string | `"17.0.5"` | Forgejo container image tag |
| `image.digest` | string | `""` | Optional immutable image digest (`sha256:...`) |
| `image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `image.rootless` | bool | `true` | Append `-rootless` tag suffix and apply rootless defaults |
| `image.fullOverride` | string | `""` | Complete image reference override (ignores registry/repo/tag/digest) |
| `imagePullSecrets` | list | `[]` | Secrets for authenticating against private container registries |
| `podSecurityContext` | map | `fsGroup: 1000` | Pod-level security context |
| `containerSecurityContext` | map | `1000:1000`, non-root, RO rootfs, drop `ALL`, add `SYS_CHROOT` | Container-level security context for init and main containers |
| `securityContext` | map | `{}` | Deprecated fallback for `containerSecurityContext` |
| `podDisruptionBudget` | map | unset | Optional `PodDisruptionBudgetSpec` (`minAvailable` / `maxUnavailable`) |
| `service.http.type` | string | `"ClusterIP"` | Kubernetes Service type for HTTP traffic |
| `service.http.port` | int | `3000` | Service port for HTTP traffic |
| `service.http.annotations` | map | `{}` | Annotations attached to the HTTP Service |
| `service.http.labels` | map | `{}` | Additional labels attached to the HTTP Service |
| `service.http.extraPorts` | list | `[]` | Additional ports exposed on the HTTP Service |
| `service.ssh.type` | string | `"ClusterIP"` | Kubernetes Service type for SSH traffic |
| `service.ssh.port` | int | `22` | Service port for SSH traffic |
| `service.ssh.hostPort` | int | unset | Optional hostPort for SSH container port |
| `service.ssh.annotations` | map | `{}` | Annotations attached to the SSH Service |
| `service.ssh.labels` | map | `{}` | Additional labels attached to the SSH Service |
| `httpRoute.enabled` | bool | `false` | Enable Gateway API `HTTPRoute` resource |
| `httpRoute.annotations` | map | `{}` | Annotations for the `HTTPRoute` |
| `httpRoute.parentRefs` | list | `[{name: "contour", namespace: "projectcontour"}]` | Target Gateway references for `HTTPRoute` |
| `httpRoute.hostnames` | list | `[]` | Hostnames matched by the `HTTPRoute` |
| `httpRoute.matches.path` | map | `{type: "PathPrefix", value: "/"}` | Path match rule for `HTTPRoute` |
| `httpRoute.matches.timeouts` | map | `{}` | Optional request/backendRequest timeouts |
| `httpRoute.filters` | list | `[]` | Optional Gateway API HTTP filters |
| `httpRoute.port` | int | `service.http.port` | Target backend Service port for `HTTPRoute` |
| `httpRoute.terminate` | bool | `true` | Whether Gateway terminates TLS (controls `ROOT_URL` scheme) |
| `tcpRoute.enabled` | bool | `false` | Enable Gateway API `TCPRoute` for SSH traffic |
| `tcpRoute.annotations` | map | `{}` | Annotations for the `TCPRoute` |
| `tcpRoute.parentRefs` | list | `[]` | Target Gateway references for `TCPRoute` |
| `tcpRoute.port` | int | `service.ssh.port` | Target backend Service port for `TCPRoute` |
| `route.enabled` | bool | `false` | Enable OpenShift/OKD `Route` resource |
| `route.host` | string | `""` | Hostname for OpenShift `Route` |
| `route.tls.termination` | string | `"edge"` | TLS termination mode (`edge`, `passthrough`, `reencrypt`) |
| `route.tls.insecureEdgeTerminationPolicy` | string | `"Redirect"` | Behavior for insecure HTTP connections |
| `resources` | map | `100m/256Mi` req, `1000m/512Mi` lim | CPU/memory requests and limits for the Forgejo container |
| `initContainers.resources` | map | `100m/128Mi` req, `500m/256Mi` lim | CPU/memory requests and limits for all init containers |
| `replicaCount` | int | `1` | Number of Deployment replicas (`>1` requires RWX PVC and HA indexer) |
| `schedulerName` | string | `""` | Optional custom Kubernetes scheduler name |
| `nodeSelector` | map | `{}` | Node labels required for pod scheduling |
| `tolerations` | list | `[]` | Tolerations for pod assignment to tainted nodes |
| `affinity` | map | unset | Affinity and anti-affinity scheduling rules |
| `topologySpreadConstraints` | list | `[]` | Pod distribution rules across failure domains |
| `dnsPolicy` | string | `""` | Pod DNS policy |
| `dnsConfig` | map | unset | Custom Pod DNS configuration |
| `priorityClassName` | string | `""` | PriorityClass assigned to pods |
| `deployment.env` | list | `[]` | Additional environment variables passed to init and main containers |
| `deployment.terminationGracePeriodSeconds` | int | `60` | Seconds to wait before forcibly terminating pods |
| `deployment.labels` | map | `{}` | Additional labels on the Deployment and pods |
| `deployment.annotations` | map | `{}` | Additional annotations on the Deployment |
| `serviceAccount.create` | bool | `true` | Create a dedicated ServiceAccount for Forgejo pods |
| `serviceAccount.name` | string | `""` | Override name for the ServiceAccount (defaults to instance name) |
| `serviceAccount.automountServiceAccountToken` | bool | `false` | Mount Kubernetes API token into application pods |
| `serviceAccount.imagePullSecrets` | list | `[]` | Image pull secrets attached to the ServiceAccount |
| `serviceAccount.annotations` | map | `{}` | Annotations added to the ServiceAccount |
| `serviceAccount.labels` | map | `{}` | Labels added to the ServiceAccount |
| `persistence.enabled` | bool | `true` | Enable persistent storage at `/data` (`emptyDir` if `false`) |
| `persistence.create` | bool | `true` | Create the PersistentVolumeClaim |
| `persistence.mount` | bool | `true` | Mount the PersistentVolumeClaim into containers |
| `persistence.claimName` | string | `"gitea-shared-storage"` | Name of the PVC to create or reuse |
| `persistence.size` | string | `"10Gi"` | Requested storage size for the PVC |
| `persistence.accessModes` | list | `["ReadWriteOnce"]` | PVC access modes (forced to `ReadWriteMany` when `replicaCount > 1`) |
| `persistence.storageClass` | string | `""` | StorageClass name (inherits `global.storageClass`) |
| `persistence.subPath` | string | `""` | Subdirectory of the volume to mount at `/data` |
| `persistence.volumeName` | string | `""` | Bind PVC to a specific PersistentVolume |
| `persistence.annotations` | map | `{"helm.sh/resource-policy": "keep"}` | Annotations on the PVC |
| `extraContainers` | list | `[]` | Additional sidecar containers in the pod |
| `extraVolumes` | list | `[]` | Additional volumes mounted into the pod |
| `extraContainerVolumeMounts` | list | `[]` | Extra volume mounts for the main Forgejo container only |
| `extraInitVolumeMounts` | list | `[]` | Extra volume mounts for init containers only |
| `extraVolumeMounts` | list | `[]` | Deprecated extra mounts applied to both init and main containers |
| `initPreScript` | string | `""` | Bash snippet prepended to `init_directory_structure.sh` |
| `signing.enabled` | bool | `false` | Enable GPG or SSH commit signing (mutually exclusive) |
| `signing.gpgHome` | string | `"/data/git/.gnupg"` | `GNUPGHOME` path for GPG signing |
| `signing.privateKey` | string | `""` | Inline armored GPG private key |
| `signing.existingSecret` | string | `""` | Existing Secret containing GPG `privateKey` |
| `signing.ssh.privateKey` | string | `""` | Inline SSH signing private key |
| `signing.ssh.existingSecret` | string | `""` | Existing Secret containing SSH `privateKey` |
| `gitea.admin.existingSecret` | string | `""` | Existing Secret with `username` and `password` keys |
| `gitea.admin.username` | string | `"gitea_admin"` | Admin username created during init |
| `gitea.admin.password` | string | auto-derived | Admin password (deterministic 30-char fallback if unset) |
| `gitea.admin.email` | string | `"gitea@local.domain"` | Admin user email address |
| `gitea.admin.passwordMode` | string | `"keepUpdated"` | Password sync mode (`keepUpdated`, `initialOnlyNoReset`, `initialOnlyRequireReset`) |
| `gitea.metrics.enabled` | bool | `false` | Enable Forgejo Prometheus `/metrics` endpoint |
| `gitea.metrics.serviceMonitor.enabled` | bool | `false` | Create a Prometheus Operator `ServiceMonitor` |
| `gitea.metrics.serviceMonitor.namespace` | string | instance namespace | Namespace where the `ServiceMonitor` is created |
| `gitea.metrics.serviceMonitor.additionalLabels` | map | `{}` | Extra labels for Prometheus `ServiceMonitor` selection |
| `gitea.ldap` | list | `[]` | LDAP authentication sources provisioned by `configure-gitea` |
| `gitea.oauth` | list | `[]` | OAuth2/OIDC authentication sources provisioned by `configure-gitea` |
| `gitea.additionalConfigSources` | list | `[]` | Extra Secret/ConfigMap volume sources merged into `app.ini` |
| `gitea.additionalConfigFromEnvs` | list | `[]` | Extra `FORGEJO__*` env vars injected into `init-app-ini` |
| `gitea.podAnnotations` | map | `{}` | Extra annotations added to the pod template |
| `gitea.ssh.logLevel` | string | `"INFO"` | OpenSSH log level (rootful image only) |
| `gitea.config` | map | `APP_NAME`, `RUN_MODE: "prod"`, `server`, `database: sqlite3`, etc. | Forgejo `app.ini` configuration overrides |
| `gitea.livenessProbe` | map | `enabled: true`, TCP `http` (`200s/10s/1s/10`) | Liveness probe settings for the Forgejo container |
| `gitea.readinessProbe` | map | `enabled: true`, HTTP `/api/healthz` (`5s/10s/1s/3`) | Readiness probe settings for the Forgejo container |
| `gitea.startupProbe` | map | `enabled: false`, TCP `http` (`60s/10s/1s/10`) | Startup probe settings for the Forgejo container |
| `test.enabled` | bool | `false` | Run the `test-http-connection` Timoni test Job |
| `test.image.name` | string | `"busybox"` | Container image name for the test Job |
| `test.image.tag` | string | `"latest"` | Container image tag for the test Job |
| `extraDeploy` | list | `[]` | Additional arbitrary Kubernetes manifests to deploy |

## Recommended values

For production deployments, supply an external PostgreSQL database and Valkey/Redis cache, reference admin credentials via `existingSecret`, keep `automountServiceAccountToken: false` with the rootless hardened `containerSecurityContext`, expose via Gateway API `httpRoute`, and enable Prometheus metrics:

```cue
values: {
	httpRoute: {
		enabled:   true
		hostnames: ["git.example.com"]
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "gateway-system"
		}]
	}
	podDisruptionBudget: {
		minAvailable: 1
	}
	persistence: {
		size:         "50Gi"
		storageClass: "fast-ssd"
	}
	resources: {
		requests: {
			cpu:    "250m"
			memory: "512Mi"
		}
		limits: {
			cpu:    "2000m"
			memory: "2Gi"
		}
	}
	podSecurityContext: {
		fsGroup: 1000
		seccompProfile: {
			type: "RuntimeDefault"
		}
	}
	containerSecurityContext: {
		allowPrivilegeEscalation: false
		privileged:               false
		readOnlyRootFilesystem:   true
		runAsNonRoot:             true
		runAsUser:                1000
		runAsGroup:               1000
		capabilities: {
			drop: ["ALL"]
		}
	}
	gitea: {
		admin: {
			existingSecret: "forgejo-admin-credentials"
			email:          "admin@example.com"
			passwordMode:   "initialOnlyNoReset"
		}
		metrics: {
			enabled: true
			serviceMonitor: {
				enabled: true
			}
		}
		additionalConfigSources: [
			{secret: secretName: "forgejo-db-config"},
		]
	}
}
```

## Additional Resources
- [Official Forgejo Website](https://forgejo.org/)
- [Official Forgejo Repository](https://codeberg.org/forgejo/forgejo)
- [Forgejo Documentation](https://forgejo.org/docs/latest/)
- [Forgejo Config Cheat Sheet](https://forgejo.org/docs/latest/admin/config-cheat-sheet/)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 0.1.1 - 2026-12-29
- Updated Forgejo image (`code.forgejo.org/forgejo/forgejo`) to `17.0.5` (`17.0.5-rootless`).

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Forgejo module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| Forgejo (`forgejo`) | Deployment | 12 points | ✅ |
| PostgreSQL (`forgejo-postgresql`) | StatefulSet | 14 points | ✅ |
| Redis / Valkey (`forgejo-redis`) | StatefulSet | 14 points | ✅ |
