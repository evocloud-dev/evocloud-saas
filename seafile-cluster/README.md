# Seafile Pro Cluster

## Description

[Seafile Pro](https://www.seafile.com/) is an enterprise, high-performance open-source file sync and share platform with built-in collaboration, version control, encryption, and team libraries. This Timoni module deploys **Seafile Pro 14.0** in cluster mode on Kubernetes, aligned with the upstream [haiwen/seafile-helm-chart 14.0 cluster chart](https://github.com/haiwen/seafile-helm-chart/blob/main/template/14.0/cluster/values.yaml), complete with bundled MariaDB and Valkey/Redis backing services and optional Gateway API routing.

## Application Information

- **Version:** 14.0 (`14.0-latest`)
- **Official Website:** [https://www.seafile.com/](https://www.seafile.com/)
- **Upstream Project:** [https://github.com/haiwen/seafile-helm-chart](https://github.com/haiwen/seafile-helm-chart)
- **Container Base:**
  - Seafile Pro Cluster: [docker.io/seafileltd/seafile-pro-mc](https://hub.docker.com/r/seafileltd/seafile-pro-mc) (`seafileltd/seafile-pro-mc:14.0-latest`)
  - MariaDB Database: [docker.io/library/mariadb](https://hub.docker.com/_/mariadb) (`docker.io/library/mariadb:12.3`)
  - Valkey / Redis Cache: [docker.io/valkey/valkey](https://hub.docker.com/r/valkey/valkey) (`docker.io/valkey/valkey:9.2`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components

- **Seafile Frontend (`<name>-frontend`):** Cluster frontend Deployment serving the web UI, API, and reverse-proxying Seahub on container port `80`, with a `wait-for-deps` initContainer ensuring MariaDB and Redis are reachable before startup.
- **Seafile Backend (`<name>-backend`):** Dedicated single-replica cluster backend Deployment handling background jobs and cluster management tasks.
- **MariaDB Database (`<name>-mariadb`):** Optional bundled MariaDB StatefulSet (`docker.io/library/mariadb:12.3`) with `8Gi` persistent storage and health probes, automatically wired to `SEAFILE_MYSQL_DB_HOST` when enabled.
- **Valkey / Redis Cache (`<name>-redis`):** Optional bundled Valkey StatefulSet (`docker.io/valkey/valkey:9.2`) with `1Gi` AOF persistent storage and health probes, automatically wired as Seafile 14.0's default `CACHE_PROVIDER: "redis"`.
- **Shared Data PVC (`<name>-data`):** PersistentVolumeClaim (`10Gi`) mounted at `/shared` for Seafile cluster configuration and disk-backed file storage (when `SEAF_SERVER_STORAGE_TYPE` is `"disk"`).
- **ConfigMap & Secret (`<name>-env`, `<name>-secret`):** Environment configuration and credentials (supports `existingSecret.name` for externally managed or ESO-synced Secrets).
- **Kubernetes Services (`<name>`, `<name>-mariadb`, `<name>-redis`):** ClusterIP Services exposing the Seafile frontend (`80`), MariaDB (`3306`), and Valkey/Redis (`6379`).
- **Gateway API HTTPRoute (`<name>`):** Optional `gateway.networking.k8s.io/v1` `HTTPRoute` for external HTTP/HTTPS exposure.

## Prerequisites

- Kubernetes cluster v1.20+ (recommended v1.30+)
- [Timoni CLI](https://timoni.sh) v0.17+ installed locally
- Optional: [Gateway API](https://gateway-api.sigs.k8s.io) CRDs if `httpRoute.enabled` is `true`
- Optional: External MariaDB, Redis, S3 object storage, or SeaSearch/Elasticsearch instances for multi-node production deployments

## Install

### 1. First-Time Deployment (`initMode: true`)

On a brand-new deployment, `values.cue` defaults to `initMode: true` and `configs.seafileFrontendReplicas: 1` so Seafile initializes `ccnet_db`, `seafile_db`, `seahub_db`, and `/shared/seafile/conf` cleanly:

```bash
timoni -n default apply seafile ./seafile-cluster
```

### 2. Switch to Normal Cluster Mode (`initMode: false`)

After initial setup completes and the Seafile UI is accessible, create a `my-values.cue` file to disable `initMode` and scale the frontend replicas:

```cue
package main

values: {
	initMode: false
	configs: {
		seafileFrontendReplicas: 2
	}
	env: {
		SEAFILE_SERVER_HOSTNAME: "seafile.example.com"
		SEAFILE_SERVER_PROTOCOL: "https"
	}
}
```

Apply the updated values:

```bash
timoni -n default apply seafile ./seafile-cluster \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and delete all its Kubernetes resources:

```bash
timoni -n default delete seafile
```

## Configuration

### General values

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `initMode` | `bool` | `true` | Enable first-time cluster DB & config initialization (set `false` after initial boot) |
| `existingSecret.name` | `string` | `""` | Pre-existing Kubernetes Secret name (when set, skips Timoni-managed Secret) |
| `configs.seafileFrontendReplicas` | `int` | `1` | Number of Seafile frontend replicas (scale to `2+` after `initMode: false`) |
| `configs.image` | `string` | `"seafileltd/seafile-pro-mc:14.0-latest"` | Seafile Pro Cluster container image |
| `configs.seafileDataVolume.storage` | `string` | `"10Gi"` | PVC capacity for `/shared` data volume |
| `env.TIME_ZONE` | `string` | `"UTC"` | Container timezone |
| `env.SEAFILE_SERVER_HOSTNAME` | `string` | `"seafile.example.com"` | External domain or IP for Seafile web UI (no `:port`) |
| `env.SEAFILE_SERVER_PROTOCOL` | `string` | `"http"` | External protocol (`http` or `https`) |
| `env.SEAFILE_MYSQL_DB_HOST` | `string` | `""` | External MariaDB host (empty auto-wires bundled `<name>-mariadb`) |
| `env.SEAFILE_MYSQL_DB_PORT` | `string` | `"3306"` | MariaDB port |
| `env.SEAFILE_MYSQL_DB_USER` | `string` | `"seafile"` | Application database user |
| `env.CACHE_PROVIDER` | `string` | `"redis"` | Cache backend (`redis` default in 14.0; `memcached` optional fallback) |
| `env.REDIS_HOST` | `string` | `""` | External Redis host (empty auto-wires bundled `<name>-redis`) |
| `env.REDIS_PORT` | `string` | `"6379"` | Redis port |
| `env.SEAF_SERVER_STORAGE_TYPE` | `string` | `"disk"` | Storage backend (`disk` or `s3`) |
| `env.ENABLE_NOTIFICATION_SERVER` | `string` | `"false"` | Enable Seafile Notification Server integration |
| `env.ENABLE_SEADOC` | `string` | `"false"` | Enable SeaDoc collaborative editor integration |
| `env.ENABLE_SEAFILE_AI` | `string` | `"false"` | Enable Seafile AI integration |
| `env.ENABLE_METADATA_MANAGEMENT` | `string` | `"false"` | Enable Seafile 14.0 metadata management |
| `env.ENABLE_SEARCH` | `string` | `"false"` | Enable full-text search integration |
| `env.SEARCH_ENGINE` | `string` | `"seasearch"` | Search engine (`seasearch` or `elasticsearch`) |
| `env.INIT_SEAFILE_ADMIN_EMAIL` | `string` | `"admin@example.com"` | Initial admin email (used during `initMode: true`) |
| `httpRoute.enabled` | `bool` | `false` | Render Gateway API `HTTPRoute` resource |
| `extraResources.frontend` | `object` | `100m/256Mi` – `1/1Gi` | CPU/Memory requests and limits for frontend pods |
| `extraResources.backend` | `object` | `100m/256Mi` – `1/1Gi` | CPU/Memory requests and limits for backend pod |
| `serviceAccountName` | `string` | `"default"` | ServiceAccount for Seafile frontend and backend pods |
| `automountServiceAccountToken` | `bool` | `false` | Disable Kubernetes API token automounting |
| `mariadb.enabled` | `bool` | `true` | Deploy bundled MariaDB StatefulSet |
| `mariadb.image` | `string` | `"docker.io/library/mariadb:12.3"` | MariaDB container image |
| `mariadb.serviceAccountName` | `string` | `"default"` | ServiceAccount for MariaDB pod |
| `mariadb.persistence.size` | `string` | `"8Gi"` | MariaDB PVC storage size |
| `redis.enabled` | `bool` | `true` | Deploy bundled Valkey/Redis StatefulSet |
| `redis.image` | `string` | `"docker.io/valkey/valkey:9.2"` | Valkey/Redis container image |
| `redis.serviceAccountName` | `string` | `"default"` | ServiceAccount for Valkey/Redis pod |
| `redis.persistence.size` | `string` | `"1Gi"` | Valkey/Redis PVC storage size |

## Recommended Values

For production deployments, disable bundled single-node dependencies in favor of managed/HA services and provide credentials via `existingSecret`:

```cue
package main

values: {
	initMode: false
	existingSecret: {
		name: "seafile-external-secret"
	}
	configs: {
		seafileFrontendReplicas: 2
	}
	mariadb: {
		enabled: false
	}
	redis: {
		enabled: false
	}
	env: {
		SEAFILE_SERVER_HOSTNAME: "seafile.example.com"
		SEAFILE_SERVER_PROTOCOL: "https"
		SEAFILE_MYSQL_DB_HOST:   "mariadb-prod.db.svc.cluster.local"
		REDIS_HOST:              "redis-prod.cache.svc.cluster.local"
	}
}
```

## Additional Resources

- [Official Seafile Website](https://www.seafile.com/)
- [Seafile 14.0 Cluster Helm Chart](https://github.com/haiwen/seafile-helm-chart/blob/main/template/14.0/cluster/values.yaml)
- [Seafile Manual](https://manual.seafile.com/)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 0.1.0 - 2026-12-28
- **Changed:** Upgraded Seafile Pro Cluster image to `14.0-latest` and aligned configuration with the upstream 14.0 cluster chart, switching default `CACHE_PROVIDER` to `redis`.
- **Added:** Optional bundled MariaDB (`docker.io/library/mariadb:12.3`) and Valkey/Redis (`docker.io/valkey/valkey:9.2`) StatefulSets with dedicated `serviceAccountName`, non-root security contexts, health probes, and `wait-for-deps` initContainers.
- **Added:** Seafile 14.0 metadata & unified search environment variables (`ENABLE_METADATA_MANAGEMENT`, `ENABLE_SEARCH`, `SEARCH_ENGINE`, `SEASEARCH_TOKEN`, `ELASTICSEARCH_PASSWORD`) and `existingSecret` support.
- **Added:** Optional `gateway.networking.k8s.io/v1` `HTTPRoute` template with configurable `parentRefs`, `hostnames`, and `pathPrefix`.

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Seafile Cluster module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| MariaDB Database (`seafile-mariadb`) | StatefulSet | 13 points | ✅ |
| Valkey / Redis Cache (`seafile-redis`) | StatefulSet | 13 points | ✅ |
| Seafile Frontend (`seafile-frontend`) | Deployment | 10 points | ⚠️ |
| Seafile Backend (`seafile-backend`) | Deployment | 10 points | ⚠️ |
