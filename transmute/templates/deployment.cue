// SPDX-License-Identifier: Apache-2.0

package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata:   #config.metadata
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.replicaCount
		strategy: {
			type: "Recreate"
		}
		selector: matchLabels: #config.selector.labels
		template: {
			metadata: {
				labels: #config.selector.labels & {
					if #config.podLabels != _|_ {
						#config.podLabels
					}
				}
				if #config.podAnnotations != _|_ && len(#config.podAnnotations) > 0 {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:            #config._serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
				securityContext: #config.podSecurityContext
				containers: [
					{
						name:            "transmute"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						securityContext: #config.securityContext
						ports: [
							{
								name:          "http"
								containerPort: #config.containerPorts.http
								protocol:      "TCP"
							},
						]
						env: [
							{name: "PORT", value: "\(#config.containerPorts.http)"},
							{name: "HOME", value: "/tmp/home"},
							{name: "XDG_CACHE_HOME", value: "/tmp/cache"},
							{name: "DATA_DIR", value: #config.config.dataDir},
							{name: "CONVERSION_WORKER_CONCURRENCY", value: "\(#config.config.conversionWorkerConcurrency)"},
							{name: "CONVERSION_JOB_STALE_AFTER_MINUTES", value: "\(#config.config.conversionJobStaleAfterMinutes)"},
							{name: "COMPRESSION_WORKER_CONCURRENCY", value: "\(#config.config.compressionWorkerConcurrency)"},
							{name: "INVALIDATE_PDF_DIGITAL_SIGNATURES", value: "\(#config.config.invalidatePdfDigitalSignatures)"},
							{name: "MAX_CHUNK_SIZE", value: "\(#config.config.maxChunkSize)"},
							{name: "ALLOW_UNAUTHENTICATED", value: "\(#config.config.allowUnauthenticated)"},
							{name: "AUTH_ALGORITHM", value: #config.auth.algorithm},
							{name: "AUTH_ACCESS_TOKEN_EXPIRE_MINUTES", value: "\(#config.auth.accessTokenExpireMinutes)"},
							{
								name: "AUTH_SECRET_KEY"
								valueFrom: secretKeyRef: {
									name: #config._secretName
									key:  #config.auth.secretKeyKey
								}
							},
							if #config.config.appUrl != "" {
								{name: "APP_URL", value: #config.config.appUrl}
							},
							if #config.config.domainAuthConfigPath != "" {
								{name: "DOMAIN_AUTH_CONFIG_PATH", value: #config.config.domainAuthConfigPath}
							},
							if #config.oidc.enabled {
								{name: "OIDC_ISSUER_URL", value: #config.oidc.issuerUrl}
							},
							if #config.oidc.enabled && #config.oidc.internalUrl != "" {
								{name: "OIDC_INTERNAL_URL", value: #config.oidc.internalUrl}
							},
							if #config.oidc.enabled {
								{name: "OIDC_CLIENT_ID", value: #config.oidc.clientId}
							},
							if #config.oidc.enabled {
								{
									name: "OIDC_CLIENT_SECRET"
									valueFrom: secretKeyRef: {
										name: #config._secretName
										key:  #config.oidc.clientSecretKey
									}
								}
							},
							if #config.oidc.enabled {
								{name: "OIDC_DISPLAY_NAME", value: #config.oidc.displayName}
							},
							if #config.oidc.enabled {
								{name: "OIDC_USERNAME_CLAIM", value: #config.oidc.usernameClaim}
							},
							if #config.oidc.enabled {
								{name: "OIDC_AUTO_CREATE_USERS", value: "\(#config.oidc.autoCreateUsers)"}
							},
							if #config.oidc.enabled {
								{name: "OIDC_AUTO_LAUNCH", value: "\(#config.oidc.autoLaunch)"}
							},
							for e in #config.env {e},
						]
						if len(#config.envFrom) > 0 {
							envFrom: #config.envFrom
						}
						livenessProbe:  #config.livenessProbe
						readinessProbe: #config.readinessProbe
						startupProbe:   #config.startupProbe
						resources:      #config.resources
						volumeMounts: [
							{
								name:      "data"
								mountPath: #config.persistence.mountPath
							},
							{
								name:      "tmp"
								mountPath: "/tmp"
							},
							for vm in #config.volumeMounts {vm},
						]
					},
				]
				volumes: [
					{
						name: "data"
						persistentVolumeClaim: claimName: #config._claimName
					},
					{
						name:     "tmp"
						emptyDir: {}
					},
					for v in #config.volumes {v},
				]
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.affinity) > 0 {
					affinity: #config.affinity
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if len(#config.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
			}
		}
	}
}
