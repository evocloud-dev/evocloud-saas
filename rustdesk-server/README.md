# RustDesk Server

## Description
[RustDesk Server OSS](https://rustdesk.com/) is an open-source, self-hosted remote desktop rendezvous (`hbbs`) and relay (`hbbr`) server. It registers peer IDs in SQLite, coordinates NAT traversal and peer-to-peer hole punching, and relays encrypted remote desktop sessions whenever direct peer-to-peer connectivity is unavailable.

> [!NOTE]
> RustDesk Server OSS is a headless server with **no built-in web UI or console**. Retrieve the generated public `Key:` from the `hbbs` and `hbbr` container logs and configure it in your RustDesk client alongside your ID and Relay server addresses:
> ```shell
> kubectl -n <namespace> logs deployment/<fullname> -c hbbs
> kubectl -n <namespace> logs deployment/<fullname> -c hbbr
> ```

## Application Information
- **Version:** 1.1.16
- **Upstream Project:** [https://github.com/rustdesk/rustdesk-server](https://github.com/rustdesk/rustdesk-server)
- **Container Base:** [docker.io/rustdesk/rustdesk-server](https://hub.docker.com/r/rustdesk/rustdesk-server) (`docker.io/rustdesk/rustdesk-server:1.1.16`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **RustDesk Server (`deploy`):** Single-replica `Recreate` Deployment pairing two containers in one Pod sharing `/data`:
  - **Rendezvous / ID Server (`hbbs`):** Native sidecar (`initContainers` with `restartPolicy: Always`) running `/usr/bin/hbbs -p 21116 -k _` on TCP `21115` (NAT test), TCP/UDP `21116` (rendezvous), and optional WebSocket TCP `21118`, gated by a TCP `startupProbe` to serialize Ed25519 key initialization before `hbbr` starts.
  - **Relay Server (`hbbr`):** Main container running `/usr/bin/hbbr -p 21117 -k _` on TCP `21117` (relay) and optional WebSocket TCP `21119`, with configurable aggregate and per-session bandwidth limits.
- **Service (`svc`):** Exposes the 4 native TCP/UDP ports (`nat`, `rendezvous`, `rendezvous-udp`, `relay`) plus optional WebSocket ports (`rendezvous-ws`, `relay-ws`), supporting `ClusterIP`, `NodePort`, `LoadBalancer`, `externalTrafficPolicy`, dual-stack `ipFamilyPolicy`/`ipFamilies`, and explicit `nodePorts`.
- **Persistent Storage (`pvc`):** PersistentVolumeClaim (`1Gi`, `ReadWriteOnce`) storing SQLite peer registrations and the generated Ed25519 keypair, annotated with `action.timoni.sh/prune: disabled` when `persistence.retain: true` (or `emptyDir` when `persistence.enabled: false`).
- **Gateway API (`httproute-*`, `tcproute-*`, `udproute-*`):** Optional Gateway API `HTTPRoute` resources (`gateway.networking.k8s.io/v1`) for WebSocket endpoints (`hbbs` on `21118`, `hbbr` on `21119`), plus `TCPRoute` (`21115`/`21116`/`21117`) and `UDPRoute` (`21116/UDP`) resources (`gateway.networking.k8s.io/v1`) for native RustDesk traffic when `gatewayAPI.enabled: true`.
- **External Secrets (`externalsecret-*`):** Optional External Secrets Operator `ExternalSecret` resources (`external-secrets.io/v1`) for syncing the Ed25519 identity Secret externally.
- **ServiceAccount (`sa`):** Dedicated unprivileged Kubernetes ServiceAccount with `automountServiceAccountToken: false`.

## Prerequisites
- Kubernetes cluster v1.29+ (required for native `SidecarContainers` ordered startup)
- [Timoni CLI](https://timoni.sh) v0.20+ installed locally
- Optional: Gateway API controller (e.g. Envoy Gateway) when exposing WebSocket endpoints
- Optional: External Secrets Operator when `externalSecrets.enabled: true`

## Install

To create an instance using default values:

```shell
timoni -n default apply rustdesk-server ./rustdesk-server
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	server: {
		relayServers: ["relay.rustdesk.example.com:21117"]
		alwaysUseRelay: false
	}
	service: {
		type:                  "LoadBalancer"
		externalTrafficPolicy: "Local"
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply rustdesk-server ./rustdesk-server \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove its Kubernetes resources (generated PVCs with `persistence.retain: true` carry `action.timoni.sh/prune: disabled` and are retained):

```shell
timoni -n default delete rustdesk-server
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `nameOverride` | string | `""` | Override the app name in resource names |
| `fullnameOverride` | string | `""` | Override the complete resource name |
| `replicaCount` | int | `1` | Fixed to `1`; shared SQLite and in-memory relay pairs cannot scale horizontally |
| `commonLabels` | map | `{}` | Additional resource labels (cannot override selector labels) |
| `podLabels` | map | `{}` | Additional Pod labels (cannot override selector labels) |
| `podAnnotations` | map | `{}` | Additional Pod annotations |
| `imagePullSecrets` | list | `[]` | Registry credentials for pulling container images |
| `image.repository` | string | `"docker.io/rustdesk/rustdesk-server"` | Official RustDesk Server OSS repository |
| `image.tag` | string | `"1.1.16"` | Pinned upstream version (rejects floating tags like `latest`, `stable`, `main`, `master`) |
| `image.digest` | string | `""` | Optional immutable image digest |
| `image.pullPolicy` | string | `"IfNotPresent"` | Kubernetes image pull policy (`Always`, `IfNotPresent`, `Never`) |
| `server.relayServers` | list | `[]` | Client-reachable relay endpoints including port (e.g. `relay.example.com:21117`) |
| `server.alwaysUseRelay` | bool | `false` | Force relay traffic instead of attempting P2P hole punching |
| `server.rendezvousPort` | int | `21116` | Rendezvous TCP/UDP base port (`NAT = base-1`, `WebSocket = base+2`) |
| `server.relayPort` | int | `21117` | Relay TCP base port (`WebSocket = base+2`) |
| `auth.existingSecret` | string | `""` | Existing Secret containing a matching base64 Ed25519 private/public keypair |
| `auth.privateKeyKey` | string | `"id_ed25519"` | Secret key containing the 64-byte private key |
| `auth.publicKeyKey` | string | `"id_ed25519.pub"` | Secret key containing the 32-byte public key |
| `externalSecrets.enabled` | bool | `false` | Render External Secrets Operator `ExternalSecret` resources |
| `externalSecrets.refreshInterval` | string | `"1h"` | Default synchronization interval for ExternalSecrets |
| `externalSecrets.items` | list | `[]` | Complete `ExternalSecret` definitions (`name`, `fullnameOverride`, `labels`, `annotations`, `spec`) |
| `websocket.enabled` | bool | `true` | Expose derived `hbbs` (`+2`) and `hbbr` (`+2`) WebSocket ports through the Service |
| `gatewayAPI.enabled` | bool | `true` | Render Gateway API routes (`httpRoutes` require `websocket.enabled: true`) |
| `gatewayAPI.httpRoutes` | list | `id` (`hbbs`) + `relay` (`hbbr`) | WebSocket `HTTPRoute` definitions supporting `name`, `component`, `parentRefs`, `hostnames`, `rules`, `labels`, `annotations` |
| `gatewayAPI.tcpRoutes` | list | `nat` (`21115`), `rendezvous` (`21116`), `relay` (`21117`) | Native `TCPRoute` (`v1`) definitions supporting `name`, `component`, `parentRefs`, `rules`, `labels`, `annotations` |
| `gatewayAPI.udpRoutes` | list | `rendezvous-udp` (`21116/UDP`) | Native `UDPRoute` (`v1`) definitions supporting `name`, `parentRefs`, `rules`, `labels`, `annotations` |
| `hbbs.resources` | map | `100m/64Mi` req, `1/256Mi` lim | CPU/memory requests and limits for the `hbbs` sidecar |
| `hbbr.totalBandwidth` | int | `1024` | Aggregate relay bandwidth limit (upstream units of `1024*1024` bps) |
| `hbbr.singleBandwidth` | int | `128` | Per-session relay bandwidth limit (upstream Mb/s units) |
| `hbbr.limitSpeed` | int | `32` | Throttled/blacklisted session bandwidth (upstream Mb/s units) |
| `hbbr.resources` | map | `100m/64Mi` req, `1/256Mi` lim | CPU/memory requests and limits for the `hbbr` container |
| `serviceAccount.create` | bool | `true` | Create a dedicated ServiceAccount |
| `serviceAccount.name` | string | `""` | Existing account name or custom created name |
| `serviceAccount.annotations` | map | `{}` | ServiceAccount annotations |
| `serviceAccount.automountServiceAccountToken` | bool | `false` | Mount Kubernetes API token into pods |
| `podSecurityContext` | map | non-root `1000:1000`, `OnRootMismatch`, `RuntimeDefault` | Pod identity, volume ownership, and seccomp profile |
| `securityContext` | map | RO rootfs, no priv esc, drop `ALL` | Container security context applied to `hbbs` and `hbbr` |
| `service.type` | string | `"ClusterIP"` | Kubernetes Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `service.annotations` | map | `{}` | Provider-specific Service annotations |
| `service.externalTrafficPolicy` | string | `"Local"` | Source IP preservation for `NodePort` and `LoadBalancer` Services |
| `service.ipFamilyPolicy` | string | `""` | Optional IP policy (`SingleStack`, `PreferDualStack`, `RequireDualStack`) |
| `service.ipFamilies` | list | `[]` | Optional ordered IP families (e.g. `["IPv4", "IPv6"]`) |
| `service.loadBalancerClass` | string | `""` | Optional LoadBalancer implementation class |
| `service.loadBalancerSourceRanges` | list | `[]` | Optional allowed client CIDRs for compatible LoadBalancers |
| `service.nodePorts` | map | all `0` | Explicit NodePorts (`nat`, `rendezvous`, `rendezvousUdp`, `relay`, `rendezvousWs`, `relayWs`) |
| `persistence.enabled` | bool | `true` | Persist SQLite peer identities and Ed25519 keypair |
| `persistence.existingClaim` | string | `""` | Existing PVC name (skips PVC creation when set) |
| `persistence.storageClass` | string | `""` | StorageClass (`""` uses cluster default, `"-"` disables dynamic provisioning) |
| `persistence.size` | string | `"1Gi"` | Requested PVC storage capacity |
| `persistence.accessModes` | list | `["ReadWriteOnce"]` | PVC access modes (`ReadWriteOnce`, `ReadWriteOncePod`, `ReadWriteMany`) |
| `persistence.retain` | bool | `true` | Add `action.timoni.sh/prune: disabled` to retain generated PVC on uninstall |
| `persistence.annotations` | map | `{}` | Additional PVC annotations |
| `probes` | map \| null | startup `5s/2s/60`, readiness `5s/2s/3`, liveness `20s/2s/3` | TCP probe timing for `hbbs` and `hbbr` |
| `terminationGracePeriodSeconds` | int | `30` | Shutdown grace period in seconds |
| `nodeSelector` | map | `{}` | Node selection labels |
| `tolerations` | list | `[]` | Pod tolerations |
| `affinity` | map | `{}` | Pod affinity and anti-affinity rules |
| `priorityClassName` | string | `""` | Optional workload PriorityClass |
| `topologySpreadConstraints` | list | `[]` | Optional Pod topology spread constraints |

## Recommended values

For production deployments, supply an externally managed Ed25519 identity Secret (or enable `externalSecrets`), keep `automountServiceAccountToken: false` with non-root read-only rootfs and `capabilities.drop: ["ALL"]`, and preserve client source IPs via `externalTrafficPolicy: "Local"`:

```cue
values: {
	server: {
		relayServers: ["relay.rustdesk.example.com:21117"]
		alwaysUseRelay: false
	}
	auth: {
		existingSecret: "rustdesk-identity"
	}
	externalSecrets: {
		enabled: true
		items: [{
			fullnameOverride: "rustdesk-identity"
			spec: {
				secretStoreRef: {
					name: "cluster-secret-store"
					kind: "ClusterSecretStore"
				}
				data: [
					{secretKey: "id_ed25519", remoteRef: key: "rustdesk/id_ed25519"},
					{secretKey: "id_ed25519.pub", remoteRef: key: "rustdesk/id_ed25519.pub"},
				]
			}
		}]
	}
	service: {
		type:                  "LoadBalancer"
		externalTrafficPolicy: "Local"
	}
	podSecurityContext: {
		runAsNonRoot:        true
		runAsUser:           1000
		runAsGroup:          1000
		fsGroup:             1000
		fsGroupChangePolicy: "OnRootMismatch"
		seccompProfile: {
			type: "RuntimeDefault"
		}
	}
	securityContext: {
		allowPrivilegeEscalation: false
		readOnlyRootFilesystem:   true
		capabilities: {
			drop: ["ALL"]
		}
	}
	persistence: {
		enabled: true
		size:    "1Gi"
		retain:  true
	}
}
```

## Additional Resources
- [Official RustDesk Website](https://rustdesk.com/)
- [Official RustDesk Server Repository](https://github.com/rustdesk/rustdesk-server)
- [RustDesk Self-Hosting Documentation](https://rustdesk.com/docs/en/self-host/)
- [Timoni Documentation](https://timoni.sh)

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the RustDesk Server module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| RustDesk Server (`rustdesk-server`) | Deployment | 12 points | ✅ |
