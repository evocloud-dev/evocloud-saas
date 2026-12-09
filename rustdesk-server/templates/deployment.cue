package templates

import (
	"strings"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config:    #Config
	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      #config._fullname
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.replicaCount
		strategy: type: "Recreate"
		selector: matchLabels: #config._selectorLabels
		template: {
			metadata: {
				labels: {
					#config._selectorLabels
					for k, v in #config.podLabels {
						(k): v
					}
				}
				if len(#config.podAnnotations) > 0 {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:            #config._serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				securityContext:               #config.podSecurityContext
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				initContainers: [
					{
						name:            "hbbs"
						restartPolicy:   "Always"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["/usr/bin/hbbs"]
						args: [
							"-p",
							"\(#config.server.rendezvousPort)",
							"-k",
							"_",
							if len(#config.server.relayServers) > 0 {"-r"},
							if len(#config.server.relayServers) > 0 {strings.Join(#config.server.relayServers, ",")},
						]
						workingDir: "/data"
						env: [
							{
								name:  "HOME"
								value: "/data"
							},
							{
								name:  "ALWAYS_USE_RELAY"
								value: [if #config.server.alwaysUseRelay {"Y"}, "N"][0]
							},
						]
						securityContext: #config.securityContext
						resources:       #config.hbbs.resources
						ports: [
							{
								name:          "nat"
								containerPort: #config.server.rendezvousPort - 1
							},
							{
								name:          "rendezvous"
								containerPort: #config.server.rendezvousPort
							},
							{
								name:          "rendezvous-udp"
								containerPort: #config.server.rendezvousPort
								protocol:      "UDP"
							},
						]
						if #config.probes != null {
							if #config.probes.startup != null {
								startupProbe: {
									tcpSocket: port: "rendezvous"
									periodSeconds:    #config.probes.startup.periodSeconds
									timeoutSeconds:   #config.probes.startup.timeoutSeconds
									failureThreshold: #config.probes.startup.failureThreshold
								}
							}
							if #config.probes.readiness != null {
								readinessProbe: {
									tcpSocket: port: "rendezvous"
									periodSeconds:    #config.probes.readiness.periodSeconds
									timeoutSeconds:   #config.probes.readiness.timeoutSeconds
									failureThreshold: #config.probes.readiness.failureThreshold
								}
							}
							if #config.probes.liveness != null {
								livenessProbe: {
									tcpSocket: port: "rendezvous"
									periodSeconds:    #config.probes.liveness.periodSeconds
									timeoutSeconds:   #config.probes.liveness.timeoutSeconds
									failureThreshold: #config.probes.liveness.failureThreshold
								}
							}
						}
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/data"
							},
							if #config.auth.existingSecret != "" {
								{
									name:      "identity"
									mountPath: "/data/id_ed25519"
									subPath:   "private"
									readOnly:  true
								}
							},
							if #config.auth.existingSecret != "" {
								{
									name:      "identity"
									mountPath: "/data/id_ed25519.pub"
									subPath:   "public"
									readOnly:  true
								}
							},
						]
					},
				]
				containers: [
					{
						name:            "hbbr"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["/usr/bin/hbbr"]
						args: [
							"-p",
							"\(#config.server.relayPort)",
							"-k",
							"_",
						]
						workingDir: "/data"
						env: [
							{
								name:  "HOME"
								value: "/data"
							},
							{
								name:  "TOTAL_BANDWIDTH"
								value: "\(#config.hbbr.totalBandwidth)"
							},
							{
								name:  "SINGLE_BANDWIDTH"
								value: "\(#config.hbbr.singleBandwidth)"
							},
							{
								name:  "LIMIT_SPEED"
								value: "\(#config.hbbr.limitSpeed)"
							},
						]
						securityContext: #config.securityContext
						resources:       #config.hbbr.resources
						ports: [
							{
								name:          "relay"
								containerPort: #config.server.relayPort
							},
						]
						if #config.probes != null {
							if #config.probes.startup != null {
								startupProbe: {
									tcpSocket: port: "relay"
									periodSeconds:    #config.probes.startup.periodSeconds
									timeoutSeconds:   #config.probes.startup.timeoutSeconds
									failureThreshold: #config.probes.startup.failureThreshold
								}
							}
							if #config.probes.readiness != null {
								readinessProbe: {
									tcpSocket: port: "relay"
									periodSeconds:    #config.probes.readiness.periodSeconds
									timeoutSeconds:   #config.probes.readiness.timeoutSeconds
									failureThreshold: #config.probes.readiness.failureThreshold
								}
							}
							if #config.probes.liveness != null {
								livenessProbe: {
									tcpSocket: port: "relay"
									periodSeconds:    #config.probes.liveness.periodSeconds
									timeoutSeconds:   #config.probes.liveness.timeoutSeconds
									failureThreshold: #config.probes.liveness.failureThreshold
								}
							}
						}
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/data"
							},
							if #config.auth.existingSecret != "" {
								{
									name:      "identity"
									mountPath: "/data/id_ed25519"
									subPath:   "private"
									readOnly:  true
								}
							},
							if #config.auth.existingSecret != "" {
								{
									name:      "identity"
									mountPath: "/data/id_ed25519.pub"
									subPath:   "public"
									readOnly:  true
								}
							},
						]
					},
				]
				volumes: [
					if #config.auth.existingSecret != "" {
						{
							name: "identity"
							secret: {
								secretName:  #config.auth.existingSecret
								defaultMode: 0o440
								items: [
									{
										key:  #config.auth.privateKeyKey
										path: "private"
									},
									{
										key:  #config.auth.publicKeyKey
										path: "public"
									},
								]
							}
						}
					},
					{
						name: "data"
						if #config.persistence.enabled {
							persistentVolumeClaim: claimName: #config._claimName
						}
						if !#config.persistence.enabled {
							emptyDir: {}
						}
					},
				]
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if len(#config.affinity) > 0 {
					affinity: #config.affinity
				}
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
				if len(#config.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
			}
		}
	}
}
