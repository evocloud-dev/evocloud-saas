# Transmute

## Description
[Transmute](https://transmute.sh/) is a self-hosted, open-source file conversion platform for transcoding and transforming video, audio, documents, and media files. It provides a unified web interface with durable local SQLite storage, configurable worker concurrency, JWT authentication, and optional OpenID Connect (OIDC) Single Sign-On.

## Application Information
- **Version:** v2.1.1
- **Official Website:** [https://transmute.sh/](https://transmute.sh/)
- **Upstream Project:** [https://github.com/transmute-app/transmute](https://github.com/transmute-app/transmute)
- **Container Base:**
  - Transmute: [ghcr.io/transmute-app/transmute](https://github.com/transmute-app/transmute/pkgs/container/transmute) (`ghcr.io/transmute-app/transmute:v2.1.1`)
- **Deployment Type:** Timoni Module / Kubernetes Cloud-Native Workload

## Components
- **Transmute (`transmute`):** Primary single-replica (`Recreate` strategy) application Deployment (`ghcr.io/transmute-app/transmute:v2.1.1`) handling file uploads, conversion and compression workers, authentication, and OIDC callbacks on container port `8080`.
- **Persistent Storage Volume (`transmute`):** Dedicated PersistentVolumeClaim (`20Gi`, `ReadWriteOnce`) mounted at `/app/data` storing the SQLite database, users, jobs, uploads, and outputs, paired with an ephemeral `emptyDir` mounted at `/tmp` for a read-only root filesystem.
- **Auth Secret (`transmute-auth`):** Kubernetes Secret storing `AUTH_SECRET_KEY` (and `OIDC_CLIENT_SECRET` when inline OIDC is enabled), created with one-off apply semantics when no key is provided or bypassed when using `auth.existingSecret`.
- **Kubernetes Service (`transmute`):** ClusterIP Service exposing HTTP traffic on port `8080` with optional dual-stack (`ipFamilyPolicy` / `ipFamilies`) support.
- **ServiceAccount (`transmute`):** Dedicated unprivileged ServiceAccount with `automountServiceAccountToken: false`.
- **Optional Networking & Secrets:** Conditional Gateway API `HTTPRoute` and External Secrets Operator `ExternalSecret` resources.

## Prerequisites
- Kubernetes cluster v1.26+
- [Timoni CLI](https://timoni.sh) v0.17+ installed locally
- StorageClass supporting `ReadWriteOnce` PersistentVolumeClaims
- Reverse proxy, Ingress controller, or Gateway API controller for external access

## Install

To create an instance using default values:

```shell
timoni -n default apply transmute ./transmute
```

To deploy with customized values, create a `my-values.cue` file:

```cue
package main

values: {
	config: {
		appUrl: "https://transmute.example.com"
	}
	auth: {
		existingSecret: "transmute-production-auth"
	}
	resources: {
		requests: {
			cpu:    "500m"
			memory: "1Gi"
		}
		limits: {
			memory: "4Gi"
		}
	}
	persistence: {
		size: "50Gi"
	}
}
```

Apply the values to the instance:

```shell
timoni -n default apply transmute ./transmute \
  --values ./my-values.cue
```

## Uninstall

To uninstall the instance and remove all associated Kubernetes resources:

```shell
timoni -n default delete transmute
```

## Configuration

### General values

| Key | Type | Default | Description |
|---|---|---|---|
| `replicaCount` | int | `1` | Fixed to `1` because Transmute uses local SQLite state |
| `image.repository` | string | `ghcr.io/transmute-app/transmute` | Container image repository for Transmute |
| `image.tag` | string | `v2.1.1` | Container image tag (mutable tags such as `latest` are rejected) |
| `image.digest` | string | `""` | Optional container image digest |
| `image.pullPolicy` | string | `IfNotPresent` | Image pull policy (`Always`, `IfNotPresent`, `Never`) |
| `imagePullSecrets` | list | `[]` | Secrets for pulling images from private registries |
| `commonLabels` | object | `{}` | Labels added to every module resource |
| `serviceAccount.create` | bool | `true` | Create a dedicated ServiceAccount |
| `serviceAccount.name` | string | `""` | Override the ServiceAccount name |
| `serviceAccount.automountServiceAccountToken` | bool | `false` | Automount Kubernetes API credentials |
| `containerPorts.http` | int | `8080` | HTTP port exposed by the Transmute container |
| `service.type` | string | `ClusterIP` | Kubernetes Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `service.port` | int | `8080` | Kubernetes Service HTTP port |
| `service.ipFamilyPolicy` | string | `""` | Optional IP family policy (`SingleStack`, `PreferDualStack`, `RequireDualStack`) |
| `service.ipFamilies` | list | `[]` | Optional ordered Service IP families (`IPv4`, `IPv6`) |
| `config.appUrl` | string | `""` | Public URL used for OIDC callbacks and generated links |
| `config.dataDir` | string | `/app/data` | Persistent data directory (must equal `persistence.mountPath`) |
| `config.conversionWorkerConcurrency` | int | `5` | Number of concurrent conversion workers |
| `config.conversionJobStaleAfterMinutes` | int | `60` | Minutes before a conversion job is considered stale |
| `config.compressionWorkerConcurrency` | int | `5` | Number of concurrent compression workers |
| `config.invalidatePdfDigitalSignatures` | bool | `false` | Allow conversions that invalidate PDF digital signatures |
| `config.maxChunkSize` | int | `0` | Maximum upload chunk size in bytes (`0` uses upstream default) |
| `config.allowUnauthenticated` | bool | `false` | Allow requests without authentication |
| `config.domainAuthConfigPath` | string | `""` | Optional path to a domain authentication configuration file |
| `auth.secretKey` | string | `""` | JWT signing key (min 32 chars; auto-derived one-off key if empty) |
| `auth.existingSecret` | string | `""` | Existing Secret containing `AUTH_SECRET_KEY` and OIDC client secret |
| `auth.secretKeyKey` | string | `AUTH_SECRET_KEY` | Key in the Secret storing the JWT signing key |
| `auth.algorithm` | string | `HS256` | JWT signing algorithm |
| `auth.accessTokenExpireMinutes` | int | `60` | Access token lifetime in minutes |
| `oidc.enabled` | bool | `false` | Enable OpenID Connect (OIDC) Single Sign-On |
| `oidc.issuerUrl` | string | `""` | Public OIDC issuer URL (required when `oidc.enabled` is `true`) |
| `oidc.internalUrl` | string | `""` | Optional internal OIDC issuer URL for pod-to-provider traffic |
| `oidc.clientId` | string | `""` | OIDC client ID |
| `oidc.clientSecret` | string | `""` | OIDC client secret (prefer `auth.existingSecret` in production) |
| `oidc.clientSecretKey` | string | `OIDC_CLIENT_SECRET` | Key in the Secret storing the OIDC client secret |
| `oidc.displayName` | string | `SSO` | Label displayed on the SSO login button |
| `oidc.usernameClaim` | string | `preferred_username` | OIDC claim mapped to the local username |
| `oidc.autoCreateUsers` | bool | `true` | Automatically create users after successful OIDC login |
| `oidc.autoLaunch` | bool | `false` | Automatically launch OIDC from the authentication page |
| `persistence.enabled` | bool | `true` | Mandatory persistent storage for SQLite and media files |
| `persistence.size` | string | `20Gi` | PersistentVolumeClaim storage size |
| `persistence.accessModes` | list | `["ReadWriteOnce"]` | PersistentVolumeClaim access modes |
| `persistence.storageClass` | string | `""` | StorageClass name (`"-"` disables dynamic provisioning) |
| `persistence.mountPath` | string | `/app/data` | Container mount path (must match `config.dataDir`) |
| `persistence.existingClaim` | string | `""` | Name of an existing PVC to reuse |
| `resources.requests.cpu` | string | `200m` | CPU request for Transmute |
| `resources.requests.memory` | string | `256Mi` | Memory request for Transmute |
| `resources.limits.memory` | string | `2Gi` | Memory limit for Transmute |
| `gatewayAPI.enabled` | bool | `false` | Enable Gateway API `HTTPRoute` resources |
| `externalSecrets.enabled` | bool | `false` | Enable External Secrets Operator `ExternalSecret` resources |
| `podSecurityContext.runAsNonRoot` | bool | `true` | Enforce running pods as non-root user |
| `podSecurityContext.runAsUser` | int | `1000` | Pod non-root user ID |
| `podSecurityContext.fsGroup` | int | `1000` | Pod file system group ID |
| `securityContext.allowPrivilegeEscalation` | bool | `false` | Prevent container privilege escalation |
| `securityContext.readOnlyRootFilesystem` | bool | `true` | Mount container root filesystem as read-only |
| `securityContext.capabilities.drop` | list | `["ALL"]` | Drop all Linux kernel capabilities |

### Recommended values

Comply with the restricted [Kubernetes pod security standard](https://kubernetes.io/docs/concepts/security/pod-security-standards/):

```cue
values: {
	podSecurityContext: {
		runAsNonRoot: true
		runAsUser:    1000
		runAsGroup:   1000
		fsGroup:      1000
		seccompProfile: {
			type: "RuntimeDefault"
		}
	}
	securityContext: {
		allowPrivilegeEscalation: false
		readOnlyRootFilesystem:   true
		runAsNonRoot:             true
		runAsUser:                1000
		runAsGroup:               1000
		capabilities: drop: [
			"ALL",
		]
	}
}
```

## Additional Resources
- [Official Transmute Website](https://transmute.sh/)
- [Official Transmute Repository](https://github.com/transmute-app/transmute)
- [HelmForge Transmute Chart Documentation](https://helmforge.dev/docs/charts/transmute)
- [Timoni Documentation](https://timoni.sh)

## Kubesec Scan Scores

Security validation performed via [Kubesec](https://kubesec.io) static analysis across the Transmute module workloads:

| Workload | Kind | Kubesec Score | Status |
|---|---|---|---|
| Transmute (`Deployment/transmute.default`) | Deployment | 11 points | ✅ |
