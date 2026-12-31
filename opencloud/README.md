# OpenCloud

## Description

[OpenCloud](https://opencloud.eu/) is an open-source, database-free file collaboration and sync-and-share platform built in Go for native browser identity (OIDC), Graph API, and WebDAV access. Storing configuration, identity keys, file metadata, and extended attributes (`xattrs`) together on a single persistent POSIX volume without requiring external SQL databases, OpenCloud runs as a hardened monolithic Kubernetes Deployment with native TLS, `xattr` storage admission verification, optional Gateway API (`HTTPRoute` + `BackendTLSPolicy`) routing, authenticated Prometheus metrics, and External Secrets Operator integration.

## Application Information
- **Version:** `9.1.2`
- **Official Website:** [https://opencloud.eu/](https://opencloud.eu/)
- **Upstream Project:** [https://github.com/opencloud-eu/opencloud](https://github.com/opencloud-eu/opencloud)
- **Container Base:**
  - OpenCloud Server & Bootstrap Init: [docker.io/opencloudeu/opencloud](https://hub.docker.com/r/opencloudeu/opencloud) (`opencloudeu/opencloud:9.1.2`)
  - Evaluation TLS Init (OpenSSL): [docker.io/alpine/openssl](https://hub.docker.com/r/alpine/openssl) (`alpine/openssl:3.5.9`)
  - Optional Metrics Proxy Sidecar (Node.js): [docker.io/library/node](https://hub.docker.com/_/node) (`node:26.15.1-alpine3.25`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components

- **OpenCloud Server Workload (`opencloud`):** Monolithic `Deployment` (`replicas: 1`, `strategy: Recreate`) running the official OpenCloud server on port `9200` with hardened restricted security defaults (`runAsNonRoot: true`, `runAsUser: 1000`, `readOnlyRootFilesystem: true`, `allowPrivilegeEscalation: false`, `RuntimeDefault` seccomp, and `ALL` capabilities dropped) and loopback debug probes (`127.0.0.1:9205/healthz` and `/readyz`).
- **Bootstrap InitContainer (`bootstrap`):** Runs embedded `bootstrap.sh` before server startup to assemble `/runtime-trust/ca.crt`, verify POSIX extended attribute (`setfattr`/`getfattr`) support on the persistent volume, and initialize `/workspace/config/opencloud.yaml` via `opencloud init` without overwriting existing identity configuration.
- **Evaluation TLS InitContainer (`tls-init`):** Conditionally runs before `bootstrap` when `server.tls.enabled: true` and neither `server.tls.existingSecret` nor inline `server.tls.{crt,key}` is set, generating and persisting a 365-day private CA and server certificate under `/workspace/config/tls` for out-of-the-box evaluation.
- **Optional Metrics Proxy Sidecar (`metrics`):** Lightweight Node.js sidecar (`metrics-proxy.mjs`) exposing only an authenticated `GET /metrics` endpoint on port `9464` proxying to loopback `127.0.0.1:9205/metrics` without mounting the workspace volume or Bearer Secret.
- **Services (`opencloud`, `opencloud-metrics`):** Kubernetes ClusterIP Service exposing port `9200` (with optional dual-stack `ipFamilyPolicy`/`ipFamilies`) and optional metrics Service on port `9464`.
- **ConfigMaps (`opencloud-bootstrap`, `opencloud-metrics`, `opencloud-backend-ca`):** Embedded `bootstrap.sh` script, optional `metrics-proxy.mjs` proxy script, and optional Gateway backend CA certificate ConfigMap.
- **Secrets (`opencloud-bootstrap`, `opencloud-tls`, `opencloud-metrics`):** Retained (`action.timoni.sh/prune: disabled`) Secrets for initial administrator bootstrap password (`one-off`), optional inline TLS material, and optional metrics Bearer token (`one-off`), automatically skipped when corresponding `existingSecret` values are provided.
- **PersistentVolumeClaim (`opencloud`):** Single `20Gi` `ReadWriteOnce` workspace volume storing both `/etc/opencloud` (`subPath: config`) and `/var/lib/opencloud` (`subPath: data`) with `action.timoni.sh/prune: disabled` when `persistence.retain: true`.
- **ServiceAccount (`opencloud`):** Dedicated unprivileged Kubernetes ServiceAccount with `automountServiceAccountToken: false`.
- **Gateway API (`HTTPRoute` & `BackendTLSPolicy`):** Optional `gateway.networking.k8s.io/v1` `HTTPRoute` resources (with unique name enforcement and default backend targeting the OpenCloud Service) paired with `BackendTLSPolicy` for verified end-to-end HTTPS to the backend Service.
- **Prometheus Operator (`ServiceMonitor`, `PrometheusRule`):** Optional authenticated Bearer-token `ServiceMonitor` and `PrometheusRule` alerting on `OpenCloudMetricsUnavailable`.
- **ExternalSecret (`external-secrets.io/v1`):** Optional External Secrets Operator resources for syncing bootstrap, TLS, or metrics credentials from external secret stores.

## Prerequisites

- Kubernetes cluster v1.26+ (v1.30+ recommended)
- [Timoni CLI](https://timoni.sh) v0.17+ installed locally
- A `StorageClass` backed by a filesystem that supports user extended attributes (`xattrs`) for `persistence.enabled: true`
- Optional: [Gateway API](https://gateway-api.sigs.k8s.io) CRDs and controller (e.g. Envoy Gateway) if `gatewayAPI.enabled` is active
- Optional: [Prometheus Operator](https://prometheus-operator.dev/) CRDs if `metrics.serviceMonitor.enabled` or `metrics.prometheusRule.enabled` is active
- Optional: [External Secrets Operator](https://external-secrets.io) if `externalSecrets.enabled` is active

## Install

To create an instance using default values:

```shell
timoni -n default apply opencloud ./opencloud
```

To deploy with customized production values, create a `my-values.cue` file:

```cue
package main

values: {
	server: {
		publicUrl: "https://files.example.com"
		tls: existingSecret: "opencloud-server-tls"
		backendTLS: caCertificateRefs: [
			{
				group: ""
				kind:  "ConfigMap"
				name:  "opencloud-backend-ca"
			},
		]
	}
	bootstrap: existingSecret: "opencloud-initial-admin"
	persistence: size: "100Gi"
	gatewayAPI: {
		enabled: true
		httpRoutes: [
			{
				parentRefs: [
					{
						name:        "shared"
						namespace:   "gateway-system"
						sectionName: "https"
					},
				]
				hostnames: ["files.example.com"]
			},
		]
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply opencloud ./opencloud \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all associated Kubernetes resources:

```shell
timoni -n default delete opencloud
```

> Note: Retained PVCs (`persistence.retain: true`) and managed Secrets annotated with `action.timoni.sh/prune: disabled` are preserved on uninstall.

## Configuration

### General values

> Managed security environment variables (`OC_URL`, `OC_INSECURE`, `OC_CONFIG_DIR`, `OC_BASE_DATA_PATH`, `IDM_CREATE_DEMO_USERS`, `IDM_ADMIN_PASSWORD`, `PROXY_TLS`, `PROXY_HTTP_ADDR`, `PROXY_DEBUG_ADDR`, `PROXY_DEBUG_TOKEN`, `PROXY_DEBUG_PPROF`, `PROXY_DEBUG_ZPAGES`, `SSL_CERT_FILE`, `PROXY_OIDC_INSECURE`, `AUTH_BEARER_OIDC_INSECURE`, `PROXY_ENABLE_BASIC_AUTH`, `PROXY_TRANSPORT_TLS_CERT`, `PROXY_TRANSPORT_TLS_KEY`, `OC_FORCE_CONFIG_OVERWRITE`) are protected and cannot be overridden via `extraEnv`.

| Key | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `global` | `object` | `{}` | Global values accepted for parent-chart compatibility |
| `nameOverride` | `string` | `""` | Override the chart name used in resource names |
| `fullnameOverride` | `string` | `""` | Override the complete resource name (defaults to Timoni instance name) |
| `commonLabels` | `object` | `{}` | Labels added to every resource (cannot override selector labels) |
| `commonAnnotations` | `object` | `{}` | Annotations added to every resource |
| `replicaCount` | `int` | `1` | Fixed to `1` monolithic replica (distributed HA is not supported) |
| `image.repository` | `string` | `"docker.io/opencloudeu/opencloud"` | OpenCloud container image repository |
| `image.tag` | `string` | `"9.1.2"` | Verified stable image tag (`latest`, `stable`, `main`, `master`, `dev` rejected) |
| `image.digest` | `string` | `""` | Optional immutable OCI manifest digest |
| `image.pullPolicy` | `string` | `"IfNotPresent"` | Kubernetes image pull policy |
| `imagePullSecrets` | `list` | `[]` | Registry credentials for private image mirrors |
| `server.port` | `int` | `9200` | Application HTTP(S) container port (`1024`–`65535`) |
| `server.publicUrl` | `string` | `""` | Canonical `https://` origin shared by browser redirects and native OIDC clients |
| `server.tls.enabled` | `bool` | `true` | Enable native TLS on the OpenCloud proxy (`PROXY_TLS`) |
| `server.tls.existingSecret` | `string` | `""` | Existing `kubernetes.io/tls` Secret name (recommended in production) |
| `server.tls.crt` | `string` | `""` | Optional inline server certificate PEM (used with `key` when `existingSecret` is empty) |
| `server.tls.key` | `string` | `""` | Optional inline server private key PEM (used with `crt` when `existingSecret` is empty) |
| `server.tls.caCrt` | `string` | `""` | Optional inline CA certificate PEM for trust bundle and Gateway backend CA ConfigMap |
| `server.tls.initImage.repository` | `string` | `"docker.io/alpine/openssl"` | Init container image used for evaluation self-signed TLS generation |
| `server.tls.initImage.tag` | `string` | `"3.5.9"` | Init container image tag |
| `server.tls.initImage.digest` | `string` | `""` | Optional immutable OCI manifest digest for `tls-init` |
| `server.tls.initImage.pullPolicy` | `string` | `"IfNotPresent"` | Pull policy for `tls-init` |
| `server.trustedCaSecret` | `string` | `""` | Optional Secret containing additional trusted issuer CA certificates |
| `server.trustedCaKey` | `string` | `"ca.crt"` | Secret key containing the trusted issuer CA certificate |
| `server.backendTLS.enabled` | `bool` | `true` | Render Gateway API `BackendTLSPolicy` when Gateway API and native TLS are enabled |
| `server.backendTLS.hostname` | `string` | `""` | Backend certificate DNS identity (empty derives hostname from `server.publicUrl`) |
| `server.backendTLS.caCertificateRefs` | `list` | `[]` | `BackendTLSPolicy` ConfigMap CA references for an operator-owned TLS certificate |
| `server.backendTLS.useSystemCAs` | `bool` | `false` | Use controller system roots (`wellKnownCACertificates: System`); mutually exclusive with `caCertificateRefs` |
| `extraEnv` | `list` | `[]` | Additional environment variables for `bootstrap` and `opencloud` containers |
| `serviceAccount.create` | `bool` | `true` | Create a dedicated ServiceAccount with no API permissions |
| `serviceAccount.name` | `string` | `""` | Existing or overridden ServiceAccount name |
| `serviceAccount.annotations` | `object` | `{}` | Additional ServiceAccount annotations |
| `serviceAccount.automountServiceAccountToken` | `bool` | `false` | Keep the Kubernetes API token unmounted inside pods |
| `service.type` | `string` | `"ClusterIP"` | Kubernetes Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `service.port` | `int` | `9200` | Service port (`1`–`65535`) |
| `service.annotations` | `object` | `{}` | Additional Service annotations |
| `service.ipFamilyPolicy` | `string` | `""` | Service IP family policy (`SingleStack`, `PreferDualStack`, `RequireDualStack`) |
| `service.ipFamilies` | `list` | `[]` | Requested IP families (up to 2 of `IPv4`, `IPv6`) |
| `externalSecrets.enabled` | `bool` | `false` | Render External Secrets Operator `ExternalSecret` resources |
| `externalSecrets.refreshInterval` | `string` | `"1h"` | Default refresh interval when omitted in item `spec` |
| `externalSecrets.items` | `list` | `[]` | `ExternalSecret` definitions (`name`, `fullnameOverride`, `labels`, `annotations`, `spec`) |
| `probes.startup` | `object` | `{enabled: true, failureThreshold: 60, periodSeconds: 5, timeoutSeconds: 5}` | Startup probe calling `http://127.0.0.1:9205/healthz` |
| `probes.readiness` | `object` | `{enabled: true, failureThreshold: 3, periodSeconds: 10, timeoutSeconds: 5}` | Readiness probe calling `http://127.0.0.1:9205/readyz` |
| `probes.liveness` | `object` | `{enabled: true, failureThreshold: 3, periodSeconds: 20, timeoutSeconds: 5}` | Liveness probe calling `http://127.0.0.1:9205/healthz` |
| `resources.requests.cpu` | `string` | `"250m"` | Compute CPU request for `bootstrap` and `opencloud` containers |
| `resources.requests.memory` | `string` | `"512Mi"` | Compute memory request for `bootstrap` and `opencloud` containers |
| `resources.limits.cpu` | `string` | `"2"` | Compute CPU limit for `bootstrap` and `opencloud` containers |
| `resources.limits.memory` | `string` | `"2Gi"` | Compute memory limit for `bootstrap` and `opencloud` containers |
| `podSecurityContext.runAsNonRoot` | `bool` | `true` | Enforce non-root execution |
| `podSecurityContext.runAsUser` | `int` | `1000` | Non-root pod UID |
| `podSecurityContext.runAsGroup` | `int` | `1000` | Non-root pod GID |
| `podSecurityContext.fsGroup` | `int` | `1000` | Filesystem group GID for persistent workspace |
| `podSecurityContext.fsGroupChangePolicy` | `string` | `"OnRootMismatch"` | Volume ownership change policy |
| `podSecurityContext.seccompProfile.type` | `string` | `"RuntimeDefault"` | Pod seccomp profile type |
| `securityContext.allowPrivilegeEscalation` | `bool` | `false` | Prevent privilege escalation |
| `securityContext.readOnlyRootFilesystem` | `bool` | `true` | Mount container root filesystem as read-only |
| `securityContext.capabilities.drop` | `list` | `["ALL"]` | Drop all Linux capabilities |
| `podLabels` | `object` | `{}` | Additional pod labels (cannot override selector labels) |
| `podAnnotations` | `object` | `{}` | Additional pod annotations |
| `nodeSelector` | `object` | `{}` | Node labels required for pod scheduling |
| `tolerations` | `list` | `[]` | Node taints tolerated by the pod |
| `affinity` | `object` | `{}` | Pod scheduling affinity rules |
| `topologySpreadConstraints` | `list` | `[]` | Pod topology spread constraints |
| `priorityClassName` | `string` | `""` | Scheduling priority class name |
| `terminationGracePeriodSeconds` | `int` | `30` | Grace period for HTTP shutdown (seconds) |
| `persistence.enabled` | `bool` | `true` | Persist `/etc/opencloud` and `/var/lib/opencloud` on a PVC (uses `emptyDir` if `false`) |
| `persistence.existingClaim` | `string` | `""` | Existing PVC name containing matching config and data with xattrs |
| `persistence.storageClass` | `string` | `""` | StorageClass name (`""` uses cluster default; `"-"` sets empty `storageClassName`) |
| `persistence.size` | `string` | `"20Gi"` | Requested PVC storage capacity |
| `persistence.accessModes` | `list` | `["ReadWriteOnce"]` | PVC access modes |
| `persistence.retain` | `bool` | `true` | Retain PVC on uninstall (`action.timoni.sh/prune: disabled`) |
| `persistence.annotations` | `object` | `{}` | Additional PVC annotations |
| `bootstrap.password` | `string` | `"ChangeMeOpenCloud123!"` | Initial admin password (at least 16 characters; ignored when `existingSecret` is set) |
| `bootstrap.existingSecret` | `string` | `""` | Existing Secret name containing initial admin password |
| `bootstrap.passwordKey` | `string` | `"admin-password"` | Secret key containing the initial administrator password |
| `runtime.temporarySize` | `string` | `"1Gi"` | Bounded `emptyDir` size limit for `/tmp` |
| `metrics.enabled` | `bool` | `false` | Enable authenticated metrics proxy sidecar and metrics Service |
| `metrics.port` | `int` | `9464` | Metrics HTTP port (must differ from `server.port` and `9205`) |
| `metrics.existingSecret` | `string` | `""` | Existing Secret containing the metrics Bearer token |
| `metrics.token` | `string` | `""` | Optional inline metrics Bearer token (at least 16 characters; defaults to evaluation token if empty) |
| `metrics.tokenKey` | `string` | `"token"` | Secret key containing the metrics Bearer token |
| `metrics.image.repository` | `string` | `"docker.io/library/node"` | Metrics proxy sidecar image repository |
| `metrics.image.tag` | `string` | `"26.15.1-alpine3.25"` | Metrics proxy sidecar image tag |
| `metrics.image.digest` | `string` | `""` | Optional immutable OCI manifest digest for metrics sidecar |
| `metrics.image.pullPolicy` | `string` | `"IfNotPresent"` | Metrics sidecar image pull policy |
| `metrics.resources.requests.cpu` | `string` | `"10m"` | Compute CPU request for metrics sidecar |
| `metrics.resources.requests.memory` | `string` | `"32Mi"` | Compute memory request for metrics sidecar |
| `metrics.resources.limits.cpu` | `string` | `"100m"` | Compute CPU limit for metrics sidecar |
| `metrics.resources.limits.memory` | `string` | `"128Mi"` | Compute memory limit for metrics sidecar |
| `metrics.serviceMonitor.enabled` | `bool` | `false` | Render Prometheus Operator `ServiceMonitor` (requires `metrics.enabled: true`) |
| `metrics.serviceMonitor.labels` | `object` | `{}` | Additional `ServiceMonitor` metadata labels |
| `metrics.serviceMonitor.interval` | `string` | `"30s"` | Prometheus scrape interval |
| `metrics.serviceMonitor.scrapeTimeout` | `string` | `"10s"` | Prometheus scrape timeout |
| `metrics.prometheusRule.enabled` | `bool` | `false` | Render Prometheus Operator `PrometheusRule` (requires `metrics.enabled: true`) |
| `metrics.prometheusRule.labels` | `object` | `{}` | Additional `PrometheusRule` metadata labels |
| `metrics.prometheusRule.additionalRules` | `list` | `[]` | Additional alerting/recording rules appended to the rule group |
| `gatewayAPI.enabled` | `bool` | `false` | Render Gateway API `HTTPRoute` resources (and `BackendTLSPolicy` when `server.tls.enabled: true`) |
| `gatewayAPI.httpRoutes` | `list` | `[]` | Canonical `HTTPRoute` definitions (`name`, `labels`, `annotations`, `parentRefs`, `hostnames`, `rules`) |

## Additional Resources

- **Official Website:** [https://opencloud.eu/](https://opencloud.eu/)
- **Upstream Source Code:** [https://github.com/opencloud-eu/opencloud](https://github.com/opencloud-eu/opencloud)
- **Helm Chart Documentation:** [https://helmforge.dev/docs/charts/opencloud](https://helmforge.dev/docs/charts/opencloud)
- **Timoni Documentation:** [https://timoni.sh/](https://timoni.sh/)

## Changelog

### 0.1.1 - 2026-12-30
- **Changed:** Upgraded OpenCloud container image from `9.1.1` to `9.1.2` (`docker.io/opencloudeu/opencloud:9.1.2`).
- **Changed:** Upgraded Metrics Proxy Sidecar Node.js image from `24.21.0-alpine3.23` to `26.15.1-alpine3.25` (`docker.io/library/node:26.15.1-alpine3.25`).

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the OpenCloud module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| OpenCloud Server (`opencloud`) | Deployment | 12 points | ✅ |
