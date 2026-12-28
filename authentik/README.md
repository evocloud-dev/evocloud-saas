# Authentik

## Description
[authentik](https://goauthentik.io/) is an open-source Identity Provider (IdP) focused on flexibility and versatility. It supports OAuth2/OIDC, SAML, LDAP, RADIUS, SCIM, and forward-auth Proxy providers, with customizable authentication flows, blueprints, and managed outposts.

## Application Information
- **Version:** `2026.11.1`
- **Upstream Project:** [https://github.com/goauthentik/authentik](https://github.com/goauthentik/authentik)
- **Container Base:** [ghcr.io/goauthentik/server](https://github.com/goauthentik/authentik/pkgs/container/server) (`ghcr.io/goauthentik/server:2026.11.1`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **Authentik Server (`<name>-server`):** Deployment running `ghcr.io/goauthentik/server:2026.11.1` with `args: ["server"]`. Serves the web UI, admin interface, SSO endpoints, and API on HTTP (`9000`), HTTPS (`9443`), and Prometheus metrics (`9300`).
- **Authentik Worker (`<name>-worker`):** Deployment running `ghcr.io/goauthentik/server:2026.11.1` with `args: ["worker"]`. Executes background tasks, blueprint reconciliation, and outpost management, with `ak healthcheck` probes and optional ConfigMap/Secret blueprint mounts.
- **Configuration Secret (`<name>`):** Opaque Kubernetes Secret containing `AUTHENTIK_*` environment variables (and optional GeoIP credentials), or an existing Secret referenced via `authentik.existingSecret.secretName`.
- **Server Service (`<name>-server`):** Exposes HTTP (`80` -> `9000`) and HTTPS (`443` -> `9443`) ports, supporting `ClusterIP`, `NodePort`, and `LoadBalancer`.
- **Gateway API (`<name>-server` / `<name>-server-<route>`):** Optional Gateway API `HTTPRoute` resources (`gateway.networking.k8s.io/v1`) under `server.route.*`, including optional HTTP-to-HTTPS redirect routes.
- **ServiceAccount & RBAC (`authentik`):** Dedicated ServiceAccount, namespaced `Role` & `RoleBinding`, optional `ClusterRole` & `ClusterRoleBinding`, and optional `kubernetes.io/service-account-token` Secret.
- **Autoscaling & Availability:** Optional `HorizontalPodAutoscaler` (`autoscaling/v2`) and `PodDisruptionBudget` (`policy/v1`) for both server and worker.
- **Observability:** Optional metrics Services (`<name>-server-metrics`, `<name>-worker-metrics`), Prometheus Operator `ServiceMonitor` resources, and `PrometheusRule` with recording rules and alerts.
- **GeoIP Sidecar (`geoip`):** Optional `ghcr.io/maxmind/geoipupdate:v8.0.0` sidecar on server and worker pods sharing an `emptyDir` `/geoip` volume.
- **PostgreSQL (`<name>-postgresql`):** Optional embedded PostgreSQL StatefulSet stack (`postgresql.enabled: true`) mirroring the chart's PostgreSQL subchart: `StatefulSet` (`docker.io/library/postgres:17.11-trixie`), `Service`, headless `Service` (`-hl`), `ConfigMap` (`-configuration` & `-extended-configuration`), `Secret`, `ServiceAccount`, `PodDisruptionBudget`, and `NetworkPolicy`.

## Prerequisites
- Kubernetes cluster v1.20+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- An external PostgreSQL database reachable from the cluster
- Optional: Gateway API CRDs and controller (e.g. Envoy Gateway) when `server.route.main.enabled: true`
- Optional: Prometheus Operator CRDs when `serviceMonitor.enabled: true` or `prometheus.rules.enabled: true`

## Install

To create an instance using default values:

```shell
timoni -n default apply authentik ./authentik
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	authentik: {
		secret_key: "your-generated-secret-key"
		postgresql: {
			host:     "postgres.default.svc"
			name:     "authentik"
			user:     "authentik"
			password: "your-db-password"
		}
	}
	server: {
		replicas: 2
		route: main: {
			enabled: true
			hostnames: ["auth.example.com"]
			parentRefs: [{
				name:      "eg"
				namespace: "envoy-gateway-system"
			}]
		}
	}
	worker: {
		replicas: 2
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply authentik ./authentik \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and delete all its Kubernetes resources:

```shell
timoni -n default delete authentik
```

## Configuration

### General & Global values

| Key | Type | Default | Description |
|---|---|---|---|
| `nameOverride` | `string` | `""` | Override the chart name |
| `fullnameOverride` | `string` | `""` | Override the fullname |
| `global.namespaceOverride` | `string` | `""` | Override the namespace for deployed resources |
| `global.additionalLabels` | `map` | `{}` | Common labels applied to all resources |
| `global.revisionHistoryLimit` | `int` | `3` | Number of old ReplicaSets to retain |
| `global.image.repository` | `string` | `"ghcr.io/goauthentik/server"` | Container image repository for server and worker |
| `global.image.tag` | `string` | `"2026.11.1"` | Container image tag |
| `global.image.digest` | `string` | `""` | Optional immutable image digest |
| `global.image.pullPolicy` | `string` | `"IfNotPresent"` | Kubernetes image pull policy |
| `global.imagePullSecrets` | `list` | `[]` | Registry credentials for private registries |
| `global.securityContext` | `map` | `1000:1000`, `fsGroup: 1000` | Pod-level security context shared by server and worker |
| `global.affinity.podAntiAffinity` | `string` | `"soft"` | Pod anti-affinity preset (`none`, `soft`, `hard`) |
| `global.affinity.nodeAffinity.type` | `string` | `"hard"` | Node affinity preset (`none`, `soft`, `hard`) |
| `global.addPrometheusAnnotations` | `bool` | `false` | Add `prometheus.io/scrape` & `prometheus.io/port` annotations to metrics Services |
| `global.env` / `global.envFrom` | `list` | `[]` | Environment variables / `envFrom` passed to server and worker |
| `global.volumes` / `global.volumeMounts` | `list` | `[]` | Additional volumes and mounts for server and worker |

### Authentik & Blueprints values

| Key | Type | Default | Description |
|---|---|---|---|
| `authentik.enabled` | `bool` | `true` | Create the Authentik configuration Secret |
| `authentik.existingSecret.secretName` | `string` | `""` | Use an existing Secret instead of creating one |
| `authentik.log_level` | `string` | `"info"` | Log level for server and worker |
| `authentik.secret_key` | `string` | `""` | Secret key used for cookie signing and unique user IDs |
| `authentik.web.path` | `string` | `"/"` | Base web path (must include leading and trailing `/`) |
| `authentik.postgresql.host` | `string` | `"<name>-postgresql"` | PostgreSQL hostname |
| `authentik.postgresql.port` | `int` | `5432` | PostgreSQL port |
| `authentik.postgresql.name` | `string` | `"authentik"` | PostgreSQL database name |
| `authentik.postgresql.user` | `string` | `"authentik"` | PostgreSQL username |
| `authentik.postgresql.password` | `string` | `""` | PostgreSQL password |
| `authentik.email.*` | `map` | port `587`, timeout `30` | Optional SMTP settings (`host`, `port`, `username`, `password`, `use_tls`, `use_ssl`, `from`) |
| `authentik.error_reporting.enabled` | `bool` | `false` | Opt-in Sentry error reporting |
| `blueprints.configMaps` | `list` | `[]` | ConfigMaps mounted into worker at `/blueprints/mounted/cm-<name>` |
| `blueprints.secrets` | `list` | `[]` | Secrets mounted into worker at `/blueprints/mounted/secret-<name>` |

### Server & Worker values

| Key | Type | Default | Description |
|---|---|---|---|
| `server.enabled` / `worker.enabled` | `bool` | `true` | Enable server / worker resources |
| `server.replicas` / `worker.replicas` | `int` | `1` | Number of replicas (ignored when HPA is enabled) |
| `server.resources` / `worker.resources` | `map` | `100m/512Mi` req, `512Mi` lim | Container CPU/memory requests and limits |
| `server.serviceAccountName` / `worker.serviceAccountName` | `string \| null` | `null` (uses `serviceAccount.fullnameOverride`) | ServiceAccount for server / worker pods |
| `server.automountServiceAccountToken` / `worker.automountServiceAccountToken` | `bool` | `false` | Mount Kubernetes API token into pods |
| `server.containerSecurityContext` / `worker.containerSecurityContext` | `map` | non-root, RO rootfs, drop `ALL`, `RuntimeDefault` | Container security context |
| `server.autoscaling.enabled` / `worker.autoscaling.enabled` | `bool` | `false` | Enable `HorizontalPodAutoscaler` (`minReplicas: 1`, `maxReplicas: 5`, CPU `50%`) |
| `server.pdb.enabled` / `worker.pdb.enabled` | `bool` | `false` | Enable `PodDisruptionBudget` |
| `server.service.type` | `string` | `"ClusterIP"` | Server Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `server.route.main.enabled` | `bool` | `false` | Enable Gateway API `HTTPRoute` for server |
| `server.metrics.enabled` / `worker.metrics.enabled` | `bool` | `false` | Deploy metrics Service (`9300`) |
| `server.metrics.serviceMonitor.enabled` / `worker.metrics.serviceMonitor.enabled` | `bool` | `false` | Deploy Prometheus Operator `ServiceMonitor` |

### ServiceAccount, GeoIP & Prometheus values

| Key | Type | Default | Description |
|---|---|---|---|
| `serviceAccount.create` | `bool` | `true` | Create ServiceAccount and RBAC resources |
| `serviceAccount.fullnameOverride` | `string` | `"authentik"` | Name of the created ServiceAccount and Role/RoleBinding |
| `serviceAccount.clusterRole.enabled` | `bool` | `true` | Create ClusterRole and ClusterRoleBinding for CRD discovery |
| `serviceAccount.serviceAccountSecret.enabled` | `bool` | `false` | Create `kubernetes.io/service-account-token` Secret |
| `geoip.enabled` | `bool` | `false` | Enable MaxMind GeoIP update sidecars on server and worker |
| `geoip.resources` | `map` | `100m/128Mi` req, `128Mi` lim | Resource requests and limits for GeoIP sidecar |
| `prometheus.rules.enabled` | `bool` | `false` | Deploy Authentik `PrometheusRule` recording rules and alerts |
| `postgresql.enabled` | `bool` | `true` | Deploy the bundled PostgreSQL StatefulSet stack (`StatefulSet`, `Service`, `-hl`, `ConfigMap`s, `Secret`, `ServiceAccount`, `PDB`, `NetworkPolicy`) |
| `postgresql.image.*` | `map` | `docker.io/library/postgres:17.11-trixie` | PostgreSQL container image |
| `postgresql.primary.resources` | `map` | `250m/256Mi` req, `512Mi` lim | Resource requests and limits for PostgreSQL primary |
| `postgresql.primary.persistence.size` | `string` | `"8Gi"` | PVC size for PostgreSQL data volume |
| `additionalObjects` | `list` | `[]` | Extra Kubernetes manifests to deploy alongside Authentik |

## Recommended values

For production deployments, supply credentials from an existing Secret, run multiple replicas with PDBs and HPAs, and expose the server via Gateway API `HTTPRoute`:

```cue
values: {
	authentik: {
		existingSecret: {
			secretName: "authentik-config"
		}
	}
	server: {
		replicas: 2
		autoscaling: {
			enabled:     true
			minReplicas: 2
			maxReplicas: 5
		}
		pdb: {
			enabled:      true
			minAvailable: 1
		}
		route: main: {
			enabled: true
			hostnames: ["auth.example.com"]
			parentRefs: [{
				name:      "eg"
				namespace: "envoy-gateway-system"
			}]
		}
	}
	worker: {
		replicas: 2
		pdb: {
			enabled:      true
			minAvailable: 1
		}
	}
}
```

## Additional Resources
- [Official authentik Website](https://goauthentik.io/)
- [Official authentik Documentation](https://docs.goauthentik.io/)
- [Official authentik Helm Chart](https://github.com/goauthentik/helm)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 0.1.1 - 2026-12-28
- **Changed:** Upgraded MaxMind GeoIP sidecar image from `v7.1.1` to `v8.0.0` (`ghcr.io/maxmind/geoipupdate:v8.0.0`).
- **Changed:** Synced `images.cue` and README references with Authentik server `2026.11.1`.

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Authentik module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| Authentik Server (`authentik-server`) | Deployment | 11 points | ✅ |
| Authentik Worker (`authentik-worker`) | Deployment | 11 points | ✅ |
| PostgreSQL (`authentik-postgresql`) | StatefulSet | 13 points | ✅ |
