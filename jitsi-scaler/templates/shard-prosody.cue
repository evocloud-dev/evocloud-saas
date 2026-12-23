package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ShardProsodyConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-prosody"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "prosody"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		for k, v in #shard.prosody.extraEnvs {
			"\(k)": v
		}
	}
}

#ShardProsodyCoturnConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-prosody-coturn"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "prosody"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		STUN_HOST:      #shard.turnHost
		STUN_PORT:      "\(#shard.coturn.service.ports.turn)"
		TURN_HOST:      #shard.turnHost
		TURN_PORT:      "\(#shard.coturn.service.ports.turn)"
		TURN_TRANSPORT: "udp,tcp"
		if #shard.coturn.turns.enabled {
			TURNS_HOST: #shard.turnHost
			TURNS_PORT: "\(#shard.coturn.service.ports.turns)"
		}
	}
}

#ShardProsodySecret: corev1.#Secret & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-prosody-secret"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "prosody"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	type: "Opaque"
	stringData: {
		JWT_APP_SECRET: #shard.prosody.jwt.secret
	}
}

#ShardProsodyService: corev1.#Service & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-prosody"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "prosody"
			"app.kubernetes.io/part-of":   #shardName
		}
		if len(#shard.prosody.service.annotations) > 0 {
			annotations: #shard.prosody.service.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #shard.prosody.service.type
		ports: [
			{
				name:       "tcp-bosh-insecure"
				protocol:   "TCP"
				port:       #shard.prosody.service.ports["bosh-insecure"]
				targetPort: "bosh-insecure"
			},
			{
				name:       "tcp-bosh-secure"
				protocol:   "TCP"
				port:       #shard.prosody.service.ports["bosh-secure"]
				targetPort: "bosh-secure"
			},
			{
				name:       "tcp-xmpp-component"
				protocol:   "TCP"
				port:       #shard.prosody.service.ports["xmpp-component"]
				targetPort: "xmpp-component"
			},
			{
				name:       "tcp-xmpp-c2"
				protocol:   "TCP"
				port:       #shard.prosody.service.ports["xmpp-c2s"]
				targetPort: "xmpp-c2s"
			},
			{
				name:       "tcp-xmpp-s2"
				protocol:   "TCP"
				port:       #shard.prosody.service.ports["xmpp-s2s"]
				targetPort: "xmpp-s2s"
			},
		]
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "prosody"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
}

#ShardProsodyStatefulSet: appsv1.#StatefulSet & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-prosody"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "prosody"
			"app.kubernetes.io/part-of":   #shardName
		} & #shard.prosody.labels
		if len(#shard.prosody.annotations) > 0 {
			annotations: #shard.prosody.annotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		replicas:    1
		serviceName: "\(#config.metadata.name)-\(#shardName)-prosody"
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "prosody"
			"app.kubernetes.io/part-of":   #shardName
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "prosody"
					"app.kubernetes.io/part-of":   #shardName
				} & #config.global.podLabels & #shard.prosody.podLabels
				if len(#config.global.podAnnotations) > 0 || len(#shard.prosody.podAnnotations) > 0 {
					annotations: #config.global.podAnnotations & #shard.prosody.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#shard.imagePullSecrets) > 0 {
					imagePullSecrets: #shard.imagePullSecrets
				}
				serviceAccountName:           "\(#config.metadata.name)-\(#shardName)"
				automountServiceAccountToken: #shard.prosody.automountServiceAccountToken
				securityContext:              #shard.prosody.podSecurityContext
				volumes: [
					{
						name: "run"
						emptyDir: sizeLimit: "16Mi"
					},
					{
						name: "tmp"
						emptyDir: sizeLimit: "16Mi"
					},
					if !#shard.prosody.persistence.enabled {
						name: "prosody-data"
						emptyDir: {}
					},
					if #shard.prosody.persistence.enabled && #shard.prosody.persistence.existingClaim != "" {
						name: "prosody-data"
						persistentVolumeClaim: claimName: #shard.prosody.persistence.existingClaim
					},
				]
				containers: [
					{
						name: "prosody"
						if #shard.prosody.image.tag != "" {
							image: "\(#shard.prosody.image.repository):\(#shard.prosody.image.tag)"
						}
						if #shard.prosody.image.tag == "" {
							image: "\(#shard.prosody.image.repository):\(#shard.image.tag)"
						}
						if #shard.prosody.image.pullPolicy != "" {
							imagePullPolicy: #shard.prosody.image.pullPolicy
						}
						if #shard.prosody.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: #shard.prosody.securityContext
						envFrom: [
							if #shard.prosody.jwt.existingSecretName != "" {
								secretRef: name: #shard.prosody.jwt.existingSecretName
							},
							if #shard.prosody.jwt.secret != "" && #shard.prosody.jwt.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-prosody-secret"
							},
							if #shard.jicofo.xmpp.existingSecretName != "" {
								secretRef: name: #shard.jicofo.xmpp.existingSecretName
							},
							if #shard.jicofo.xmpp.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-jicofo-secret"
							},
							if #shard.jvb.xmpp.existingSecretName != "" {
								secretRef: name: #shard.jvb.xmpp.existingSecretName
							},
							if #shard.jvb.xmpp.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-jvb-secret"
							},
							if #shard.coturn.enabled && #shard.coturn.staticAuth.existingSecretName != "" {
								secretRef: name: #shard.coturn.staticAuth.existingSecretName
							},
							if #shard.coturn.enabled && #shard.coturn.staticAuth.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-coturn-secret"
							},
							if #shard.coturn.enabled {
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-prosody-coturn"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-common"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-prosody"
							},
						]
						ports: [
							{
								name:          "xmpp-c2s"
								containerPort: #shard.prosody.service.ports["xmpp-c2s"]
								protocol:      "TCP"
							},
							{
								name:          "xmpp-s2s"
								containerPort: #shard.prosody.service.ports["xmpp-s2s"]
								protocol:      "TCP"
							},
							{
								name:          "xmpp-component"
								containerPort: #shard.prosody.service.ports["xmpp-component"]
								protocol:      "TCP"
							},
							{
								name:          "bosh-insecure"
								containerPort: #shard.prosody.service.ports["bosh-insecure"]
								protocol:      "TCP"
							},
							{
								name:          "bosh-secure"
								containerPort: #shard.prosody.service.ports["bosh-secure"]
								protocol:      "TCP"
							},
						]
						livenessProbe:  #shard.prosody.livenessProbe
						readinessProbe: #shard.prosody.readinessProbe
						if #shard.prosody.resources != _|_ {
							resources: #shard.prosody.resources
						}
						volumeMounts: [
							{
								name:      "run"
								mountPath: "/run"
							},
							{
								name:      "tmp"
								mountPath: "/tmp"
							},
							{
								name:      "prosody-data"
								mountPath: "/var/lib/prosody"
							},
						]
					},
				]
				if #shard.prosody.affinity != _|_ {
					affinity: #shard.prosody.affinity
				}
				if len(#shard.prosody.nodeSelector) > 0 {
					nodeSelector: #shard.prosody.nodeSelector
				}
				if len(#shard.prosody.tolerations) > 0 {
					tolerations: #shard.prosody.tolerations
				}
			}
		}
		if #shard.prosody.persistence.enabled && #shard.prosody.persistence.existingClaim == "" {
			volumeClaimTemplates: [
				{
					metadata: name: "prosody-data"
					spec: corev1.#PersistentVolumeClaimSpec & {
						accessModes: ["ReadWriteOnce"]
						volumeMode: "Filesystem"
						resources: requests: storage: #shard.prosody.persistence.size
						if #shard.prosody.persistence.storageClassName != "" {
							storageClassName: #shard.prosody.persistence.storageClassName
						}
					}
				},
			]
		}
	}
}
