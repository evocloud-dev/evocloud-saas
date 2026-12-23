package templates

import (
	"strings"
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ShardCoturnCertificate: {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "cert-manager.io/v1"
	kind:       "Certificate"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-coturn-tls"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	spec: {
		secretName: "\(#config.metadata.name)-\(#shardName)-coturn-tls"
		issuerRef: {
			name:  #shard.coturn.turns.certificate.issuerRef.name
			kind:  #shard.coturn.turns.certificate.issuerRef.kind
			group: #shard.coturn.turns.certificate.issuerRef.group
		}
		if #shard.turnHost != "" {
			dnsNames: [#shard.turnHost]
		}
		if #shard.turnHost == "" {
			dnsNames: [#config.haproxy.gateway.hostnames[0]]
		}
	}
}

#ShardCoturnSecret: corev1.#Secret & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-coturn-secret"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	type: "Opaque"
	stringData: {
		TURN_CREDENTIALS: #shard.coturn.staticAuth.secret
	}
}

#ShardCoturnConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-coturn"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		for k, v in #shard.coturn.extraEnvs {
			"\(k)": v
		}
	}
}

#ShardCoturnConfigsConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-coturn-configs"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		"turnserver.conf": """
			realm=\(#shard.turnHost)
			listening-port=3478
			listening-ip=0.0.0.0
			log-file=stdout
			use-auth-secret
			no-multicast-peers
			no-tcp-relay
			\(strings.Join([
					if #shard.coturn.turns.enabled {"tls-listening-port=3478"},
					if #shard.coturn.turns.enabled {"cert=/tls/tls.crt"},
					if #shard.coturn.turns.enabled {"pkey=/tls/tls.key"},
					if #shard.coturn.turns.enabled {"min-port=\(#shard.coturn.turns.relayPortRange.min)"},
					if #shard.coturn.turns.enabled {"max-port=\(#shard.coturn.turns.relayPortRange.max)"},
					if !#shard.coturn.turns.enabled {"no-tls"},
		], "\n"))
			denied-peer-ip=0.0.0.0-0.255.255.255
			denied-peer-ip=127.0.0.0-127.255.255.255
			denied-peer-ip=::1
			denied-peer-ip=100.64.0.0-100.127.255.255
			denied-peer-ip=169.254.0.0-169.254.255.255
			denied-peer-ip=10.0.0.0-10.255.255.255
			denied-peer-ip=172.16.0.0-172.31.255.255
			denied-peer-ip=192.168.0.0-192.168.255.255
			denied-peer-ip=192.0.0.0-192.0.0.255
			denied-peer-ip=192.0.2.0-192.0.2.255
			denied-peer-ip=192.88.99.0-192.88.99.255
			denied-peer-ip=198.18.0.0-198.19.255.255
			denied-peer-ip=198.51.100.0-198.51.100.255
			denied-peer-ip=203.0.113.0-203.0.113.255
			denied-peer-ip=240.0.0.0-255.255.255.255
			denied-peer-ip=64:ff9b::-64:ff9b::ffff:ffff
			denied-peer-ip=::ffff:0.0.0.0-::ffff:255.255.255.255
			denied-peer-ip=100::-100::ffff:ffff:ffff:ffff
			denied-peer-ip=2001::-2001:1ff:ffff:ffff:ffff:ffff:ffff:ffff
			denied-peer-ip=2002::-2002:ffff:ffff:ffff:ffff:ffff:ffff:ffff
			denied-peer-ip=fc00::-fdff:ffff:ffff:ffff:ffff:ffff:ffff:ffff
			denied-peer-ip=fe80::-febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff
			\(strings.Join([
			for ip in #shard.coturn.allowedPeerIPs {
				"allowed-peer-ip=\(ip)"
			},
		], "\n"))

			"""
	}
}

#ShardCoturnService: corev1.#Service & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-coturn"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		}
		if len(#shard.coturn.service.annotations) > 0 {
			annotations: #shard.coturn.service.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #shard.coturn.service.type
		if #shard.coturn.service.type == "LoadBalancer" {
			allocateLoadBalancerNodePorts: #shard.coturn.service.allocateLoadBalancerNodePorts
		}
		ports: [
			{
				name:       "udp-turn"
				protocol:   "UDP"
				port:       #shard.coturn.service.ports.turn
				targetPort: "udp-turn"
			},
			{
				name:       "tcp-turn"
				protocol:   "TCP"
				port:       #shard.coturn.service.ports.turn
				targetPort: "tcp-turn"
			},
			if #shard.coturn.turns.enabled && #shard.coturn.service.ports.turns != #shard.coturn.service.ports.turn {
				name:       "tcp-turns"
				protocol:   "TCP"
				port:       #shard.coturn.service.ports.turns
				targetPort: "tcp-turn"
			},
		]
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
}

#ShardCoturnDeployment: appsv1.#Deployment & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-coturn"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		} & #shard.coturn.labels
		if len(#shard.coturn.annotations) > 0 {
			annotations: #shard.coturn.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #shard.coturn.replicaCount
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "coturn"
			"app.kubernetes.io/part-of":   #shardName
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "coturn"
					"app.kubernetes.io/part-of":   #shardName
				} & #config.global.podLabels & #shard.coturn.podLabels
				if len(#config.global.podAnnotations) > 0 || len(#shard.coturn.podAnnotations) > 0 {
					annotations: #config.global.podAnnotations & #shard.coturn.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#shard.imagePullSecrets) > 0 {
					imagePullSecrets: #shard.imagePullSecrets
				}
				serviceAccountName:           "\(#config.metadata.name)-\(#shardName)"
				automountServiceAccountToken: #shard.coturn.automountServiceAccountToken
				securityContext:              #shard.coturn.podSecurityContext
				volumes: [
					{
						name: "config-dir"
						emptyDir: {}
					},
					{
						name: "config"
						configMap: name: "\(#config.metadata.name)-\(#shardName)-coturn-configs"
					},
					if #shard.coturn.turns.enabled && #shard.coturn.turns.certificate.existingSecretName != "" {
						name: "tls"
						secret: secretName: #shard.coturn.turns.certificate.existingSecretName
					},
					if #shard.coturn.turns.enabled && #shard.coturn.turns.certificate.existingSecretName == "" {
						name: "tls"
						secret: secretName: "\(#config.metadata.name)-\(#shardName)-coturn-tls"
					},
				]
				initContainers: [
					{
						name:  "init-coturn"
						image: #shard.coturn.initContainers.busybox.image
						if #shard.coturn.image.pullPolicy != "" {
							imagePullPolicy: #shard.coturn.image.pullPolicy
						}
						if #shard.coturn.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: {
							allowPrivilegeEscalation: false
							capabilities: drop: ["ALL"]
							privileged:             false
							readOnlyRootFilesystem: true
							runAsGroup:             1000
							runAsNonRoot:           true
							runAsUser:              1000
							seccompProfile: type: "RuntimeDefault"
						}
						command: [
							"sh",
							"-c",
							"""
								cp /turnserver.conf /config-dir/ && \\
								echo >>/config-dir/turnserver.conf && \\
								echo "static-auth-secret=$TURN_CREDENTIALS" >>/config-dir/turnserver.conf
								""",
						]
						envFrom: [
							if #shard.coturn.staticAuth.existingSecretName != "" {
								secretRef: name: #shard.coturn.staticAuth.existingSecretName
							},
							if #shard.coturn.staticAuth.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-coturn-secret"
							},
						]
						volumeMounts: [
							{
								name:      "config-dir"
								mountPath: "/config-dir"
							},
							{
								name:      "config"
								mountPath: "/turnserver.conf"
								subPath:   "turnserver.conf"
							},
						]
					},
				]
				containers: [
					{
						name:  "coturn"
						image: "\(#shard.coturn.image.repository):\(#shard.coturn.image.tag)"
						if #shard.coturn.image.pullPolicy != "" {
							imagePullPolicy: #shard.coturn.image.pullPolicy
						}
						if #shard.coturn.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: #shard.coturn.securityContext
						envFrom: [
							if #shard.coturn.staticAuth.existingSecretName != "" {
								secretRef: name: #shard.coturn.staticAuth.existingSecretName
							},
							if #shard.coturn.staticAuth.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-coturn-secret"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-common"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-coturn"
							},
						]
						ports: [
							{
								name:          "tcp-turn"
								containerPort: 3478
								protocol:      "TCP"
							},
							{
								name:          "udp-turn"
								containerPort: 3478
								protocol:      "UDP"
							},
						]
						livenessProbe:  #shard.coturn.livenessProbe
						readinessProbe: #shard.coturn.readinessProbe
						if #shard.coturn.resources != _|_ {
							resources: #shard.coturn.resources
						}
						volumeMounts: [
							{
								name:      "config-dir"
								mountPath: "/etc/coturn"
								readOnly:  true
							},
							if #shard.coturn.turns.enabled {
								name:      "tls"
								mountPath: "/tls"
								readOnly:  true
							},
						]
					},
				]
				if #shard.coturn.affinity != _|_ {
					affinity: #shard.coturn.affinity
				}
				if len(#shard.coturn.nodeSelector) > 0 {
					nodeSelector: #shard.coturn.nodeSelector
				}
				if len(#shard.coturn.tolerations) > 0 {
					tolerations: #shard.coturn.tolerations
				}
			}
		}
	}
}

#ShardExcalidrawConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-excalidraw"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "excalidraw"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		PORT: "\(#shard.excalidraw.service.port)"
		for k, v in #shard.excalidraw.extraEnvs {
			"\(k)": v
		}
	}
}

#ShardExcalidrawService: corev1.#Service & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-excalidraw"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "excalidraw"
			"app.kubernetes.io/part-of":   #shardName
		}
		if len(#shard.excalidraw.service.annotations) > 0 {
			annotations: #shard.excalidraw.service.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #shard.excalidraw.service.type
		ports: [
			{
				name:       "http"
				protocol:   "TCP"
				port:       #shard.excalidraw.service.port
				targetPort: "http"
			},
			{
				name:       "metrics"
				protocol:   "TCP"
				port:       9090
				targetPort: "metrics"
			},
		]
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "excalidraw"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
}

#ShardExcalidrawDeployment: appsv1.#Deployment & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-excalidraw"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "excalidraw"
			"app.kubernetes.io/part-of":   #shardName
		} & #shard.excalidraw.labels
		if len(#shard.excalidraw.annotations) > 0 {
			annotations: #shard.excalidraw.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "excalidraw"
			"app.kubernetes.io/part-of":   #shardName
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "excalidraw"
					"app.kubernetes.io/part-of":   #shardName
				} & #config.global.podLabels & #shard.excalidraw.podLabels
				if len(#config.global.podAnnotations) > 0 || len(#shard.excalidraw.podAnnotations) > 0 {
					annotations: #config.global.podAnnotations & #shard.excalidraw.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#shard.imagePullSecrets) > 0 {
					imagePullSecrets: #shard.imagePullSecrets
				}
				serviceAccountName:           "\(#config.metadata.name)-\(#shardName)"
				automountServiceAccountToken: #shard.excalidraw.automountServiceAccountToken
				securityContext:              #shard.excalidraw.podSecurityContext
				containers: [
					{
						name:  "excalidraw"
						image: "\(#shard.excalidraw.image.repository):\(#shard.excalidraw.image.tag)"
						if #shard.excalidraw.image.pullPolicy != "" {
							imagePullPolicy: #shard.excalidraw.image.pullPolicy
						}
						if #shard.excalidraw.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: #shard.excalidraw.securityContext
						ports: [
							{
								name:          "http"
								containerPort: #shard.excalidraw.service.port
								protocol:      "TCP"
							},
							{
								name:          "metrics"
								containerPort: 9090
								protocol:      "TCP"
							},
						]
						envFrom: [
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-common"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-excalidraw"
							},
						]
						livenessProbe:  #shard.excalidraw.livenessProbe
						readinessProbe: #shard.excalidraw.readinessProbe
						if #shard.excalidraw.resources != _|_ {
							resources: #shard.excalidraw.resources
						}
					},
				]
				if #shard.excalidraw.affinity != _|_ {
					affinity: #shard.excalidraw.affinity
				}
				if len(#shard.excalidraw.nodeSelector) > 0 {
					nodeSelector: #shard.excalidraw.nodeSelector
				}
				if len(#shard.excalidraw.tolerations) > 0 {
					tolerations: #shard.excalidraw.tolerations
				}
			}
		}
	}
}

#ShardEtherpadConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-etherpad"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "etherpad"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		PORT: "\(#shard.etherpad.service.port)"
		for k, v in #shard.etherpad.extraEnvs {
			"\(k)": v
		}
	}
}

#ShardEtherpadService: corev1.#Service & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-etherpad"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "etherpad"
			"app.kubernetes.io/part-of":   #shardName
		}
		if len(#shard.etherpad.service.annotations) > 0 {
			annotations: #shard.etherpad.service.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #shard.etherpad.service.type
		ports: [
			{
				name:       "http"
				protocol:   "TCP"
				port:       #shard.etherpad.service.port
				targetPort: "http"
			},
		]
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "etherpad"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
}

#ShardEtherpadDeployment: appsv1.#Deployment & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-etherpad"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "etherpad"
			"app.kubernetes.io/part-of":   #shardName
		} & #shard.etherpad.labels
		if len(#shard.etherpad.annotations) > 0 {
			annotations: #shard.etherpad.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "etherpad"
			"app.kubernetes.io/part-of":   #shardName
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "etherpad"
					"app.kubernetes.io/part-of":   #shardName
				} & #config.global.podLabels & #shard.etherpad.podLabels
				if len(#config.global.podAnnotations) > 0 || len(#shard.etherpad.podAnnotations) > 0 {
					annotations: #config.global.podAnnotations & #shard.etherpad.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#shard.imagePullSecrets) > 0 {
					imagePullSecrets: #shard.imagePullSecrets
				}
				serviceAccountName:           "\(#config.metadata.name)-\(#shardName)"
				automountServiceAccountToken: #shard.etherpad.automountServiceAccountToken
				securityContext:              #shard.etherpad.podSecurityContext
				containers: [
					{
						name:  "etherpad"
						image: "\(#shard.etherpad.image.repository):\(#shard.etherpad.image.tag)"
						if #shard.etherpad.image.pullPolicy != "" {
							imagePullPolicy: #shard.etherpad.image.pullPolicy
						}
						if #shard.etherpad.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: #shard.etherpad.securityContext
						ports: [
							{
								name:          "http"
								containerPort: #shard.etherpad.service.port
								protocol:      "TCP"
							},
						]
						envFrom: [
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-common"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-etherpad"
							},
						]
						livenessProbe:  #shard.etherpad.livenessProbe
						readinessProbe: #shard.etherpad.readinessProbe
						if #shard.etherpad.resources != _|_ {
							resources: #shard.etherpad.resources
						}
					},
				]
				if #shard.etherpad.affinity != _|_ {
					affinity: #shard.etherpad.affinity
				}
				if len(#shard.etherpad.nodeSelector) > 0 {
					nodeSelector: #shard.etherpad.nodeSelector
				}
				if len(#shard.etherpad.tolerations) > 0 {
					tolerations: #shard.etherpad.tolerations
				}
			}
		}
	}
}
