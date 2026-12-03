# WordPress

## Description
[WordPress](https://wordpress.org/) is the world's most widely used open-source content management system (CMS) and publishing platform, built on PHP and MySQL. It powers blogs, business websites, e-commerce stores, and multisite networks with an extensive ecosystem of themes, plugins, REST APIs, and object caching integrations.

## Application Information
- **Version:** `7.1.5`
- **Upstream Project:** [https://github.com/WordPress/WordPress](https://github.com/WordPress/WordPress) / [https://wordpress.org/](https://wordpress.org/)
- **Container Base:** [docker.io/library/wordpress](https://hub.docker.com/_/wordpress) (`docker.io/library/wordpress:7.1.5-apache`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **WordPress Application Core (`wordpress`):** Apache + PHP web server Deployment running `docker.io/library/wordpress:7.1.5-apache` with `wait-for-db`, `sync-wordpress-core`, and optional non-default Apache port init containers, plus optional Prometheus `apache-exporter` sidecar (`docker.io/lusotycoon/apache-exporter:v1.0.8`).
- **MySQL Database (`wordpress-mysql`):** Dedicated relational database StatefulSet (`docker.io/library/mysql:26.10.0`) on port `3306` with persistent volume storage (`8Gi`), immutable `my.cnf` ConfigMap, and bootstrap `initdb` script (or external MySQL/MariaDB via `database.mode: "external"`).
- **Object Cache (`objectCache`):** Optional persistent object cache supporting **Redis / Valkey** (`docker.io/valkey/valkey:9.2` StatefulSet on port `6379` with `8Gi` persistence and auth) or **Memcached** (`docker.io/library/memcached:1.6.45` StatefulSet on port `11211`), or external cache servers.
- **Persistent Storage Volumes (`pvc`):** PersistentVolumeClaim (`5Gi`, `ReadWriteOnce`) mounted to `/var/www/html` preserving `wp-content`, uploads, themes, plugins, and `wp-config.php`.
- **PHP Configuration (`cm`):** Optional immutable `ConfigMap` (`timoniv1.#ImmutableConfig`) mounting custom `php.ini` settings with automatic pod rollout on changes.
- **WP-CLI Bootstrap Job (`bootstrap`):** Optional post-install/post-upgrade Job (`docker.io/library/wordpress:cli-php8.6`) that automates `wp core install` / `wp core multisite-install`, locale activation, and permalink structure.
- **Plugin Installer Job (`plugins`):** Optional idempotent Job (`docker.io/library/wordpress:cli-php8.6`) installing and activating official WordPress.org plugins, SHA-256 verified custom plugin ZIPs, and Redis/Memcached `object-cache.php` drop-ins.
- **WP-Cron (`wpCron`):** Optional Kubernetes `CronJob` (`docker.io/curlimages/curl:8.23.0`) executing `wp-cron.php` on a schedule with `DISABLE_WP_CRON=true`.
- **S3 Backup CronJob (`backup`):** Optional scheduled `CronJob` dumping MySQL (`mysql:8.4`), archiving `wp-content` (`alpine:3.22`), and uploading to S3-compatible storage (`docker.io/helmforge/mc:1.0.0`) with static credentials or workload identity (IRSA / EKS Pod Identity).
- **Networking & Availability:** ClusterIP/NodePort/LoadBalancer `Service` (including dual-stack), Gateway API `HTTPRoute`, `HorizontalPodAutoscaler`, `PodDisruptionBudget`, `ServiceMonitor`, and `ExternalSecret` integration.
- **ServiceAccount (`serviceAccount`):** Dedicated unprivileged Kubernetes `ServiceAccount` (`automountServiceAccountToken: false`) applied across module workloads.

## Prerequisites
- Kubernetes cluster v1.26+
- [Timoni CLI](https://timoni.sh) v0.17+ installed locally
- Default StorageClass supporting `ReadWriteOnce` dynamic volume provisioning (or `ReadWriteMany` when scaling replicas > 1)
- Gateway API controller if external traffic routing is enabled

## Install

To create an instance using default values:

```shell
timoni -n default apply wordpress ./wordpress
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	wordpress: {
		siteUrl:          "https://blog.example.com"
		siteTitle:        "My WordPress Site"
		disallowFileEdit: true
	}
	gatewayAPI: {
		enabled: true
		parentRefs: [{
			name:      "public"
			namespace: "gateway-system"
		}]
		hostnames: ["blog.example.com"]
	}
	resources: {
		requests: {
			cpu:    "250m"
			memory: "256Mi"
		}
		limits: {
			cpu:    "1"
			memory: "512Mi"
		}
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply wordpress ./wordpress \
  --values ./my-values.cue
```

Validate the module locally:

```shell
timoni mod vet ./wordpress
timoni mod vet --debug ./wordpress
```

## Uninstall

To uninstall an instance and delete all its Kubernetes resources:

```shell
timoni -n default delete wordpress
```

## Configuration

### Key Configuration Parameters

| Parameter | Type | Default | Description |
|---|---|---|---|
| `replicaCount` | `int` | `1` | Number of WordPress replicas |
| `image.repository` | `string` | `"docker.io/library/wordpress"` | WordPress container image repository |
| `image.tag` | `string` | `"7.1.5-apache"` | WordPress container image tag |
| `image.pullPolicy` | `string` | `"IfNotPresent"` | [Kubernetes image pull policy](https://kubernetes.io/docs/concepts/containers/images/#image-pull-policy) |
| `containerPorts.http` | `int` | `80` | HTTP listener port configured in Apache |
| `wordpress.siteUrl` | `string` | `""` | External canonical URL of the WordPress site |
| `wordpress.siteTitle` | `string` | `"WordPress"` | Site title used during bootstrap |
| `wordpress.tablePrefix` | `string` | `"wp_"` | Database table prefix |
| `database.mode` | `string` | `"auto"` | Database mode (`auto`, `external`, `mysql`) |
| `mysql.enabled` | `bool` | `true` | Deploy companion MySQL StatefulSet |
| `mysql.image.tag` | `string` | `"26.10.0"` | MySQL container image tag |
| `mysql.primary.persistence.size` | `string` | `"8Gi"` | Persistent storage size for MySQL |
| `persistence.enabled` | `bool` | `true` | Enable persistent storage for `/var/www/html` |
| `persistence.size` | `string` | `"5Gi"` | Storage size for WordPress PVC |
| `service.type` | `string` | `"ClusterIP"` | Kubernetes Service type |
| `service.port` | `int` | `80` | Service HTTP port |
| `serviceAccount.create` | `bool` | `true` | Create a dedicated ServiceAccount across workloads |
| `gatewayAPI.enabled` | `bool` | `false` | Enable Gateway API HTTPRoute |
| `autoscaling.enabled` | `bool` | `false` | Enable HorizontalPodAutoscaler |
| `pdb.enabled` | `bool` | `false` | Enable PodDisruptionBudget |
| `metrics.enabled` | `bool` | `false` | Enable Prometheus `apache-exporter` sidecar |
| `bootstrap.enabled` | `bool` | `false` | Run WP-CLI core install bootstrap Job |
| `plugins.enabled` | `bool` | `false` | Enable declarative plugin management |
| `objectCache.enabled` | `bool` | `false` | Enable Redis or Memcached object cache |
| `objectCache.provider` | `string` | `"redis"` | Object cache backend (`redis` or `memcached`) |
| `wpCron.cronJob.enabled` | `bool` | `false` | Run scheduled `wp-cron.php` Kubernetes CronJob |
| `backup.enabled` | `bool` | `false` | Enable scheduled S3 database + `wp-content` backups |
| `externalSecrets.enabled` | `bool` | `false` | Enable External Secrets Operator integration |

## Recommended values

WordPress workloads enforce `RuntimeDefault` seccomp profiles, drop all unnecessary Linux capabilities, disable privilege escalation, and use an unprivileged dedicated `ServiceAccount` with `automountServiceAccountToken: false`:

```cue
values: {
	serviceAccount: {
		create:                       true
		automountServiceAccountToken: false
	}
	podSecurityContext: {
		seccompProfile: type: "RuntimeDefault"
	}
	securityContext: {
		allowPrivilegeEscalation: false
		capabilities: {
			drop: ["ALL"]
			add: ["CHOWN", "DAC_OVERRIDE", "FOWNER", "NET_BIND_SERVICE", "SETGID", "SETUID"]
		}
	}
	resources: {
		requests: {
			cpu:    "250m"
			memory: "256Mi"
		}
		limits: {
			cpu:    "1"
			memory: "512Mi"
		}
	}
}
```

## Additional Resources
- [Official WordPress Website](https://wordpress.org/)
- [Official WordPress Repository](https://github.com/WordPress/WordPress)
- [WordPress Documentation](https://wordpress.org/documentation/)
- [Timoni Documentation](https://timoni.sh)

## Changelog

### 3.3.3 - 2026-12-03
- **Added:** Initial Timoni module mirroring HelmForge WordPress chart `3.3.3` (`docker.io/library/wordpress:7.1.5-apache`), including MySQL (`26.10.0`), Valkey/Redis (`9.2`), Memcached (`1.6.45`), WP-CLI bootstrap/plugin Jobs (`cli-php8.6`), WP-Cron (`curl:8.23.0`), S3 backup CronJob, Gateway API, ExternalSecrets, and `timoniv1.#ImmutableConfig`.

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the WordPress module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| WordPress Application Core (`wordpress`) | Deployment | 10 points | ⚠️ |
| MySQL Database (`wordpress-mysql`) | StatefulSet | 13 points | ✅ |
| Redis Object Cache (`wordpress-redis`) | StatefulSet | 13 points | ✅ | 
| Memcached Object Cache (`wordpress-memcached`) | StatefulSet | 16 points | ✅ |
