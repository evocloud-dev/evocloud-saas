# Jitsi Scaler

## Description
[Jitsi Scaler](https://github.com/jitsi-contrib/jitsi-scaler) is a highly-available Kubernetes routing layer for deploying [Jitsi Meet](https://jitsi.org/jitsi-meet/) with multi-shard horizontal scaling. It coordinates traffic across up to 10 independent Jitsi Meet shards (`shard0`–`shard9`) behind an integrated HAProxy cluster with room-based sticky routing (`url_param(room)` for Jitsi/Excalidraw and `url_param(padId)` for Etherpad) and peer-synchronized stick-tables for seamless failover.

> [!NOTE]
> Each enabled shard (`shard0`–`shard9`) deploys a full `jitsi-meet` stack (Prosody, Jicofo, JVB, Web, and optional Coturn/Excalidraw/Etherpad) wired automatically to HAProxy (`<instance>-shardN-web:<haproxy.backend.port>`). Keep `shard0` enabled when running auxiliary services such as `coturn`, and override the default XMPP passwords (`jicofo.xmpp.password`, `jvb.xmpp.password`) before exposing outside a test cluster.

## Application Information
- **Module Version:** 0.1.0
- **Upstream Project:** [https://github.com/jitsi-contrib/jitsi-scaler](https://github.com/jitsi-contrib/jitsi-scaler)
- **Container Base:** [docker.io/library/haproxy](https://hub.docker.com/_/haproxy) (`haproxy:3.4-alpine`), [ghcr.io/jitsi/prosody](https://github.com/jitsi/docker-jitsi-meet) (`ghcr.io/jitsi/prosody:stable-11653`), [ghcr.io/jitsi/jicofo](https://github.com/jitsi/docker-jitsi-meet) (`ghcr.io/jitsi/jicofo:stable-11653`), [ghcr.io/jitsi/jvb](https://github.com/jitsi/docker-jitsi-meet) (`ghcr.io/jitsi/jvb:stable-11653`), and [ghcr.io/jitsi/web](https://github.com/jitsi/docker-jitsi-meet) (`ghcr.io/jitsi/web:stable-11653`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **HAProxy StatefulSet (`haproxySts`):** Rootless, hardened `haproxy:3.4-alpine` StatefulSet (`podManagementPolicy: Parallel`, default 2 replicas) exposing HTTP (`8080`) and peers (`8090`), with read-only root filesystem, dropped Linux capabilities, `RuntimeDefault` seccomp profile, `/tmp` `emptyDir` (`16Mi`), `checksum/config` rollout annotation, and HTTP liveness/readiness probes.
- **HAProxy ConfigMap (`haproxyCM`):** Renders `haproxy.cfg` with peer mesh synchronization (`peers mypeers`), room/pad sticky session table (`stick-table type string len 128 size 100k expire 24h`), health checks, and backend server entries for every enabled shard (`shard0`–`shard9`), plus optional `haproxy.extraEnvs`.
- **HAProxy Services (`haproxySvc`, `haproxyPeersSvc`):** ClusterIP Service (`<instance>-haproxy`) on port `8080` for client traffic and headless Service (`<instance>-haproxy-peers`, `clusterIP: None`, `publishNotReadyAddresses: true`) on port `8090` for HAProxy peer stick-table sync.
- **Jitsi Meet Shards (`shard0`–`shard9`):** Mirrors Helm's `jitsi-meet` (v3.15.0) subchart dependencies—each enabled shard deploys:
  - **Common ConfigMap (`<shard>-common-cm`):** Shared XMPP domains, `PUBLIC_URL`, WebSockets, and Octo configuration.
  - **Prosody (`<shard>-prosody-sts`, `<shard>-prosody-svc`, `<shard>-prosody-cm`):** XMPP server StatefulSet and ClusterIP Service (`5222`, `5269`, `5280`, `5281`, `5347`), plus optional JWT Secret and Coturn ConfigMap.
  - **Jicofo (`<shard>-jicofo-dep`, `<shard>-jicofo-cm`, `<shard>-jicofo-secret`):** Conference focus Deployment with REST health probes on port `8888`.
  - **JVB (`<shard>-jvb-dep-0..N`, `<shard>-jvb-cm`, `<shard>-jvb-secret`, optional `<shard>-jvb-svc`):** One Jitsi Videobridge Deployment per port in `jvb.portRangeSize` starting at `jvb.UDPPort` (`10000`–`10900`), with `hostPort` binding and graceful Colibri preStop draining.
  - **Web (`<shard>-web-dep`, `<shard>-web-svc`, `<shard>-web-cm`):** Jitsi Meet web UI Deployment and ClusterIP Service (`<instance>-<shard>-web:8000`) targeted by HAProxy.
  - **Optional Extras:** Per-shard **Coturn**, **Excalidraw**, and **Etherpad** stacks when enabled.
- **Gateway API (`haproxyGateway`, `haproxyHTTPRoute`):** Optional Gateway API `Gateway` and `HTTPRoute` (`gateway.networking.k8s.io/v1`) configured with `gatewayClassName`, `parentRefs` (e.g. `shared-gtw` in `evocloud-ns`), `hostnames`, and optional HTTPS TLS termination on port `443`, routing traffic to `<instance>-haproxy` on `haproxy.service.port`.
- **ServiceAccount (`sa`):** Dedicated unprivileged Kubernetes ServiceAccount (`serviceAccount.create: true`) with `automountServiceAccountToken: false` by default.

## Prerequisites
- Kubernetes cluster v1.20+
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- Gateway API controller (e.g. Envoy Gateway) if enabling `haproxy.gateway`

## Install

To create an instance using default values:

```shell
timoni -n default apply jitsi-scaler ./jitsi-scaler
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	haproxy: {
		replicaCount: 2
		gateway: {
			enabled:   true
			hostnames: ["meet.example.com"]
			parentRefs: [{
				name:      "shared-gtw"
				namespace: "evocloud-ns"
			}]
		}
	}
	shard0: {
		enabled:   true
		publicURL: "https://meet.example.com"
	}
	shard1: {
		enabled:   true
		publicURL: "https://meet.example.com"
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply jitsi-scaler ./jitsi-scaler \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all created Kubernetes resources:

```shell
timoni -n default delete jitsi-scaler
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `global.clusterDomain` | string | `"cluster.local"` | Kubernetes cluster DNS domain |
| `global.podLabels` | map | `{}` | Extra labels applied to all pods |
| `global.podAnnotations` | map | `{}` | Extra annotations applied to all pods |
| `serviceAccount.create` | bool | `true` | Specifies whether a ServiceAccount should be created |
| `serviceAccount.annotations` | map | `{}` | Annotations to add to the ServiceAccount |
| `serviceAccount.name` | string | `""` | ServiceAccount name override (defaults to instance name if `create: true`, else `"default"`) |
| `haproxy.enabled` | bool | `true` | Deploy HAProxy StatefulSet, ConfigMap, and Services |
| `haproxy.replicaCount` | int | `2` | Number of HAProxy replicas in the peer mesh |
| `haproxy.image.repository` | string | `"haproxy"` | HAProxy container image repository |
| `haproxy.image.tag` | string | `"3.4-alpine"` | HAProxy container image tag |
| `haproxy.image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy |
| `haproxy.image.pullSecrets` | list | `[]` | Image pull secrets for private registries |
| `haproxy.service.type` | string | `"ClusterIP"` | Kubernetes Service type for HAProxy |
| `haproxy.service.port` | int | `8080` | HAProxy HTTP frontend and Service port |
| `haproxy.service.annotations` | map | `{}` | Annotations for the HAProxy HTTP Service |
| `haproxy.servicePeers.port` | int | `8090` | Port used for HAProxy peers stick-table synchronization |
| `haproxy.backend.port` | int | `8000` | Backend Jitsi Web Service port |
| `haproxy.gateway.enabled` | bool | `false` | Enable Gateway API `Gateway` and `HTTPRoute` resources |
| `haproxy.gateway.gatewayClassName` | string | `"envoy-gateway-class"` | GatewayClass name for the `Gateway` resource |
| `haproxy.gateway.annotations` | map | `{}` | Annotations for the `Gateway` and `HTTPRoute` resources |
| `haproxy.gateway.parentRefs` | list | `[{name: "shared-gtw", namespace: "evocloud-ns"}]` | Target Gateway references (`name`, `namespace`) |
| `haproxy.gateway.hostnames` | list | `["jitsi.local"]` | Hostnames matched by the `Gateway` and `HTTPRoute` |
| `haproxy.gateway.paths` | list | `["/"]` | Path prefixes matched by the `HTTPRoute` |
| `haproxy.gateway.tls.enabled` | bool | `false` | Enable HTTPS listener with TLS termination on port `443` |
| `haproxy.gateway.tls.secretName` | string | `"jitsi-web-tls"` | TLS Secret name referenced by the HTTPS listener |
| `haproxy.livenessProbe` | map | `httpGet / :8080` | Liveness probe configuration for HAProxy |
| `haproxy.readinessProbe` | map | `httpGet / :8080` | Readiness probe configuration for HAProxy |
| `haproxy.resources` | map | `100m/128Mi` req, `500m/512Mi` lim | CPU/memory requests and limits for HAProxy pods |
| `haproxy.automountServiceAccountToken` | bool | `false` | Mount ServiceAccount token inside HAProxy pods |
| `haproxy.podSecurityContext` | map | `fsGroup: 1000` | Pod-level security context for HAProxy |
| `haproxy.securityContext` | map | `readOnlyRootFilesystem: true`, `runAsNonRoot: true`, `drop: ["ALL"]` | Container-level security context for HAProxy |
| `haproxy.extraEnvs` | map | `{}` | Additional environment key/value pairs added to the HAProxy ConfigMap |
| `haproxy.extraVolumes` | list | `[]` | Additional volumes added to the HAProxy StatefulSet |
| `haproxy.extraVolumeMounts` | list | `[]` | Additional volume mounts added to the HAProxy container |
| `haproxy.hostAliases` | list | `[]` | Custom `/etc/hosts` entries for HAProxy pods |
| `haproxy.labels` | map | `{}` | Extra labels for the HAProxy StatefulSet |
| `haproxy.annotations` | map | `{}` | Extra annotations for the HAProxy StatefulSet |
| `haproxy.podLabels` | map | `{}` | Extra labels for HAProxy pods |
| `haproxy.podAnnotations` | map | `{}` | Extra annotations for HAProxy pods |
| `haproxy.nodeSelector` | map | `{}` | Node labels required for HAProxy pod scheduling |
| `haproxy.tolerations` | list | `[]` | Tolerations for HAProxy pod scheduling |
| `haproxy.affinity` | map | `{}` | Affinity and anti-affinity rules for HAProxy pods |
| `jitsiDefaults.publicURL` | string | `""` | Base public URL shared across Jitsi shards |
| `jitsiDefaults.turnHost` | string | `""` | Base TURN hostname shared across Jitsi shards |
| `jitsiDefaults.tz` | string | `"UTC"` | Container timezone shared across Jitsi shards |
| `jitsiDefaults.websockets.xmpp.enabled` | bool | `true` | Enable XMPP WebSockets across shards |
| `jitsiDefaults.web.gateway.enabled` | bool | `false` | Disable per-shard Gateway API (traffic enters via HAProxy) |
| `jitsiDefaults.web.ingress.enabled` | bool | `false` | Disable per-shard Ingress (traffic enters via HAProxy) |
| `jitsiDefaults.octo.enabled` | bool | `true` | Enable Octo media cascading across bridges |
| `jvbDefaults.replicaCount` | int | `1` | Default JVB replicas per port |
| `jvbDefaults.portRangeSize` | int | `2` | Default number of consecutive UDP ports allocated per shard |
| `jvbDefaults.useHostPort` | bool | `true` | Bind JVB UDP ports directly via `hostPort` |
| `jvbDefaults.service.enabled` | bool | `false` | Disable JVB Service when using `hostPort` |
| `shard0.enabled` – `shard9.enabled` | bool | `true` (`shard0`–`shard1`), `false` (`shard2`–`shard9`) | Toggle individual Jitsi shards in HAProxy backend routing |
| `shard0.jvb.UDPPort` – `shard9.jvb.UDPPort` | int | `10000`–`10900` (step `100`) | Starting JVB UDP port for each shard |
| `shard0.coturn.enabled` | bool | `false` | Enable Coturn auxiliary service on `shard0` |
| `shard0.coturn.replicaCount` | int | `1` | Number of Coturn replicas on `shard0` |

## Recommended values

For production deployments, run at least 2–3 HAProxy replicas with pod anti-affinity, enable TLS via Gateway API, and enable the desired Jitsi shards:

```cue
values: {
	haproxy: {
		replicaCount: 3
		gateway: {
			enabled:   true
			hostnames: ["meet.example.com"]
			parentRefs: [{
				name:      "shared-gtw"
				namespace: "evocloud-ns"
			}]
		}
		resources: {
			requests: {
				cpu:    "200m"
				memory: "256Mi"
			}
			limits: {
				cpu:    "1000m"
				memory: "512Mi"
			}
		}
	}
	shard0: {
		enabled:   true
		publicURL: "https://meet.example.com"
	}
	shard1: {
		enabled:   true
		publicURL: "https://meet.example.com"
	}
	shard2: {
		enabled:   true
		publicURL: "https://meet.example.com"
	}
}
```

## Additional Resources
- [Official Jitsi Scaler Repository](https://github.com/jitsi-contrib/jitsi-scaler)
- [Official Jitsi Helm Repository](https://github.com/jitsi-contrib/jitsi-helm)
- [Jitsi Meet Self-Hosting Handbook](https://jitsi.github.io/handbook/docs/intro/)
- [Timoni Documentation](https://timoni.sh)

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Jitsi Scaler module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| HAProxy (`jitsi-scaler-haproxy`) | StatefulSet | 14 points | ✅ |
| Shard 0 Prosody (`jitsi-scaler-shard0-prosody`) | StatefulSet | 14 points | ✅ |
| Shard 0 Jicofo (`jitsi-scaler-shard0-jicofo`) | Deployment | 12 points | ✅ |
| Shard 0 Web (`jitsi-scaler-shard0-web`) | Deployment | 12 points | ✅ |
| Shard 0 JVB 0 (`jitsi-scaler-shard0-jvb-0`) | Deployment | 12 points | ✅ |
| Shard 0 JVB 1 (`jitsi-scaler-shard0-jvb-1`) | Deployment | 12 points | ✅ |
| Shard 1 Prosody (`jitsi-scaler-shard1-prosody`) | StatefulSet | 14 points | ✅ |
| Shard 1 Jicofo (`jitsi-scaler-shard1-jicofo`) | Deployment | 12 points | ✅ |
| Shard 1 Web (`jitsi-scaler-shard1-web`) | Deployment | 12 points | ✅ |
| Shard 1 JVB 0 (`jitsi-scaler-shard1-jvb-0`) | Deployment | 12 points | ✅ |
| Shard 1 JVB 1 (`jitsi-scaler-shard1-jvb-1`) | Deployment | 12 points | ✅ |
