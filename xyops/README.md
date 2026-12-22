# xyOps

## Description
[xyOps](https://xyops.io/) (the next-generation successor to Cronicle) is a self-hosted, open-source job scheduler, visual workflow automation, server monitoring, and incident response platform written in Node.js. It provides scheduled and event-driven job execution, branching/parallel workflows, real-time server metrics and alerts, tickets, built-in Cronicle data import, and lightweight satellite workers (`xySat`).

> [!NOTE]
> Upstream xyOps initializes with default admin credentials (`admin` / `admin`) — change them immediately after first login.


## Application Information
- **Version:** v1.1.22
- **Upstream Project:** [https://github.com/pixlcore/xyops](https://github.com/pixlcore/xyops)
- **Container Base:** [ghcr.io/pixlcore/xyops](https://github.com/pixlcore/xyops/pkgs/container/xyops) (`ghcr.io/pixlcore/xyops:v1.1.22`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **xyOps Workload (`deploy`):** Primary single-replica `Recreate` Deployment running `ghcr.io/pixlcore/xyops:v1.1.22` on HTTP port `5522` (and optional HTTPS port `5523`), with a fixed pod `hostname` matching `XYOPS_masters`, `XYOPS_*` environment configuration, an embedded local `xySat` satellite worker (`XYOPS_xysat_local: "true"` by default), `checksum/config` pod rollout annotation, startup/liveness/readiness HTTP probes targeting `/api/app/config`, and a hardened container security baseline (`allowPrivilegeEscalation: false`, `capabilities.drop: ["ALL"]`).
- **HTTP/HTTPS Service (`svc`):** Kubernetes `Service` (`ClusterIP` by default) exposing web UI, API, and WebSocket traffic (`port: 80` → `http`/`5522`) and optional HTTPS traffic (`port: 443` → `https`/`5523` when `xyops.httpsEnabled: true`).
- **Cluster & Session Secret (`secret`):** Managed Opaque `Secret` (`<instance>`) storing `secret_key` (injected as `XYOPS_secret_key`), annotated with `action.timoni.sh/prune: "disabled"` and `action.timoni.sh/one-off: "enabled"` (when `secret.value` is unset) so generated keys are retained across upgrades.
- **Persistent Storage (`pvc`):** `PersistentVolumeClaim` (`<instance>-data`, `5Gi` `ReadWriteOnce` by default) mounted at `/opt/xyops/data` for SQLite metadata (`sqlite.db`), binary storage, job logs, and backups (falls back to `emptyDir` when `persistence.enabled: false`), alongside ephemeral `emptyDir` mounts for `/opt/xyops/conf`, `/opt/xyops/logs`, and `/opt/xyops/temp`.
- **Gateway API (`httpRoute`):** Optional Gateway API `HTTPRoute` (`gateway.networking.k8s.io/v1`) routing HTTP/HTTPS traffic to the xyOps Service when `httpRoute.enabled: true`.
- **ServiceAccount (`sa`):** Dedicated unprivileged Kubernetes `ServiceAccount` (`serviceAccount.create: true`) with `automountServiceAccountToken: false`.
- **Extra Manifests (`extra-*`):** Optional arbitrary Kubernetes resources rendered alongside the workload via `extraManifests`.

## Prerequisites
- Kubernetes cluster v1.26+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- Gateway API controller (e.g. Envoy Gateway, Contour, Cilium) if using `httpRoute.enabled: true`

## Install

To create an instance using default values:

```shell
timoni -n default apply xyops ./xyops
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	httpRoute: {
		enabled:   true
		hostnames: ["xyops.example.com"]
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "evocloud-ns"
		}]
	}
	xyops: {
		baseUrl:   "https://xyops.example.com"
		emailFrom: "xyops@example.com"
		smtpHost:  "smtp.example.com"
		smtpPort:  587
		timezone:  "UTC"
	}
	persistence: {
		enabled: true
		size:    "10Gi"
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply xyops ./xyops \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all created Kubernetes resources:

```shell
timoni -n default delete xyops
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `global` | map | `{}` | Global settings shared across values files |
| `nameOverride` | string | `""` | Optional application name override |
| `fullnameOverride` | string | `""` | Optional full resource name override |
| `commonLabels` | map | `{}` | Common labels merged onto all rendered resources |
| `commonAnnotations` | map | `{}` | Common annotations merged onto all rendered resources |
| `image.repository` | string | `"ghcr.io/pixlcore/xyops"` | xyOps container image repository |
| `image.tag` | string | `"v1.1.22"` | xyOps container image tag |
| `image.digest` | string | `""` | Optional immutable image digest (`sha256:...`) |
| `image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy (`IfNotPresent`, `Always`, `Never`) |
| `imagePullSecrets` | list | `[]` | Secrets for authenticating against private container registries |
| `xyops.port` | int | `5522` | xyOps HTTP web UI, API, and WebSocket listener port (`XYOPS_WebServer__port`) |
| `xyops.httpsEnabled` | bool | `false` | Enable built-in HTTPS listener inside xyOps (`XYOPS_WebServer__https`) |
| `xyops.httpsPort` | int | `5523` | xyOps HTTPS listener port when `httpsEnabled: true` (`XYOPS_WebServer__https_port`) |
| `xyops.baseUrl` | string | `"http://localhost:5522"` | Public base URL of the xyOps instance (`XYOPS_base_app_url`) |
| `xyops.hostname` | string | `""` | Pod hostname override (defaults to instance name) |
| `xyops.masters` | string | `""` | Comma-separated conductor master hostnames (`XYOPS_masters`; defaults to pod hostname) |
| `xyops.xysatLocal` | bool | `true` | Run an embedded local `xySat` worker inside the pod (`XYOPS_xysat_local`) |
| `xyops.emailFrom` | string | `"admin@localhost"` | Email sender address for notifications (`XYOPS_email_from`) |
| `xyops.smtpHost` | string | `"localhost"` | SMTP server hostname for notifications (`XYOPS_mail_settings__host`) |
| `xyops.smtpPort` | int | `25` | SMTP server port for notifications (`XYOPS_mail_settings__port`) |
| `xyops.timezone` | string | `"UTC"` | Container timezone (`TZ`) |
| `xyops.nodeMaxMemory` | int | `768` | Node.js max old-space heap size in MB (`NODE_MAX_MEMORY`) |
| `xyops.extraEnv` | list | `[]` | Additional environment variables passed to the xyOps container (supports `XYOPS_*` overrides) |
| `secret.create` | bool | `true` | Create a managed Secret for `XYOPS_secret_key` (`existingSecret` required if `false`) |
| `secret.value` | string | auto-derived | Explicit `secret_key` value (deterministic 64-char hex fallback if empty) |
| `secret.existingSecret` | string | `""` | Existing Secret containing the `secret_key` key |
| `persistence.enabled` | bool | `true` | Enable persistent storage at `/opt/xyops/data` (`emptyDir` if `false`) |
| `persistence.size` | string | `"5Gi"` | Requested storage size for the data PVC |
| `persistence.storageClass` | string | `""` | StorageClass name (empty uses cluster default) |
| `persistence.accessModes` | list | `["ReadWriteOnce"]` | PVC access modes |
| `persistence.existingClaim` | string | `""` | Reuse an existing PVC instead of creating `<instance>-data` |
| `serviceAccount.create` | bool | `true` | Create a dedicated ServiceAccount for xyOps pods |
| `serviceAccount.name` | string | `""` | Override name for the ServiceAccount (defaults to instance name) |
| `serviceAccount.annotations` | map | `{}` | Annotations added to the ServiceAccount |
| `serviceAccount.automountServiceAccountToken` | bool | `false` | Mount Kubernetes API token into application pods |
| `service.type` | string | `"ClusterIP"` | Kubernetes Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `service.port` | int | `80` | HTTP Service port |
| `service.httpsPort` | int | `443` | HTTPS Service port (exposed when `xyops.httpsEnabled: true`) |
| `service.annotations` | map | `{}` | Annotations attached to the Service |
| `httpRoute.enabled` | bool | `false` | Enable Gateway API `HTTPRoute` resource |
| `httpRoute.annotations` | map | `{}` | Annotations for the `HTTPRoute` |
| `httpRoute.parentRefs` | list | `[{name: "shared-gtw", namespace: "evocloud-ns"}]` | Target Gateway references for `HTTPRoute` |
| `httpRoute.hostnames` | list | `[]` | Hostnames matched by the `HTTPRoute` |
| `httpRoute.matches` | list | `[{path: {type: "PathPrefix", value: "/"}}]` | Path match rules for `HTTPRoute` |
| `httpRoute.filters` | list | `[]` | Optional Gateway API HTTP filters |
| `probes.startup` | map | `enabled: true`, HTTP `/api/app/config` (`5s/5s/3s/30`) | Startup probe settings for the xyOps container |
| `probes.liveness` | map | `enabled: true`, HTTP `/api/app/config` (`0s/15s/5s/3`) | Liveness probe settings for the xyOps container |
| `probes.readiness` | map | `enabled: true`, HTTP `/api/app/config` (`0s/10s/5s/3`) | Readiness probe settings for the xyOps container |
| `resources` | map | `100m/256Mi` req, `1000m/1Gi` lim | CPU and memory requests and limits for the xyOps container |
| `podSecurityContext` | map | `{}` | Pod-level security context overrides |
| `securityContext` | map | `allowPrivilegeEscalation: false`, `drop: ["ALL"]` | Container-level security context overrides |
| `securityProfile.enabled` | bool | `false` | Enable opt-in Kubernetes security hardening profile |
| `securityProfile.automountServiceAccountToken` | bool | `false` | `automountServiceAccountToken` setting when `securityProfile.enabled: true` |
| `securityProfile.podSecurityContext` | map | `seccompProfile.type: "RuntimeDefault"` | Pod security defaults applied when `securityProfile.enabled: true` |
| `securityProfile.containerSecurityContext` | map | `allowPrivilegeEscalation: false`, `drop: ["ALL"]` | Container security defaults applied when `securityProfile.enabled: true` |
| `nodeSelector` | map | `{}` | Node labels required for pod scheduling |
| `tolerations` | list | `[]` | Tolerations for pod assignment to tainted nodes |
| `affinity` | map | `{}` | Affinity and anti-affinity scheduling rules |
| `topologySpreadConstraints` | list | `[]` | Pod distribution rules across failure domains |
| `priorityClassName` | string | `""` | PriorityClass assigned to pods |
| `terminationGracePeriodSeconds` | int | `30` | Seconds to wait before forcibly terminating pods |
| `podLabels` | map | `{}` | Extra pod labels (cannot override selector labels) |
| `podAnnotations` | map | `{}` | Extra annotations added to the pod template |
| `extraVolumes` | list | `[]` | Additional volumes mounted into the pod |
| `extraVolumeMounts` | list | `[]` | Additional volume mounts for the xyOps container |
| `extraManifests` | list | `[]` | Additional arbitrary Kubernetes manifests to deploy |

## Recommended values

For production deployments, align `xyops.nodeMaxMemory` with container memory limits, reference an external secret via `secret.existingSecret`, pass SMTP credentials from a Secret via `xyops.extraEnv`, enable `securityProfile`, and expose the UI via Gateway API `httpRoute`:

```cue
values: {
	httpRoute: {
		enabled:   true
		hostnames: ["xyops.example.com"]
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "evocloud-ns"
		}]
	}
	xyops: {
		baseUrl:       "https://xyops.example.com"
		emailFrom:     "xyops@example.com"
		smtpHost:      "smtp.example.com"
		smtpPort:      587
		timezone:      "UTC"
		nodeMaxMemory: 1536
		extraEnv: [
			{
				name: "XYOPS_mail_settings__auth__user"
				valueFrom: secretKeyRef: {
					name: "xyops-smtp-credentials"
					key:  "username"
				}
			},
			{
				name: "XYOPS_mail_settings__auth__pass"
				valueFrom: secretKeyRef: {
					name: "xyops-smtp-credentials"
					key:  "password"
				}
			},
		]
	}
	secret: {
		create:         false
		existingSecret: "xyops-cluster-secret"
	}
	persistence: {
		enabled:      true
		size:         "20Gi"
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
	securityProfile: {
		enabled: true
	}
}
```

## Additional Resources
- [Official xyOps Website](https://xyops.io/)
- [Official xyOps Repository](https://github.com/pixlcore/xyops)
- [xyOps Documentation](https://docs.xyops.io/)
- [xyOps Container Image (`ghcr.io/pixlcore/xyops`)](https://github.com/pixlcore/xyops/pkgs/container/xyops)
- [Timoni Documentation](https://timoni.sh)

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the xyOps module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| xyOps (`xyops`) | Deployment | 10 points | ⚠️ |
