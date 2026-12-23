package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ShardWebConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-web"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "web"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		DISABLE_HTTPS:        "1"
		ENABLE_HTTP_REDIRECT: "\(#shard.web.httpRedirect)"
		if #config.global.clusterDomain != "" {
			XMPP_BOSH_URL_BASE: "http://\(#config.metadata.name)-\(#shardName)-prosody.\(#config.metadata.namespace).svc.\(#config.global.clusterDomain):\(#shard.prosody.service.ports["bosh-insecure"])"
			if #shard.excalidraw.enabled {
				WHITEBOARD_COLLAB_SERVER_URL_BASE: "http://\(#config.metadata.name)-\(#shardName)-excalidraw.\(#config.metadata.namespace).svc.\(#config.global.clusterDomain):\(#shard.excalidraw.service.port)"
			}
			if #shard.etherpad.enabled {
				ETHERPAD_URL_BASE: "http://\(#config.metadata.name)-\(#shardName)-etherpad.\(#config.metadata.namespace).svc.\(#config.global.clusterDomain):\(#shard.etherpad.service.port)"
			}
		}
		if #config.global.clusterDomain == "" {
			XMPP_BOSH_URL_BASE: "http://\(#config.metadata.name)-\(#shardName)-prosody.\(#config.metadata.namespace).svc:\(#shard.prosody.service.ports["bosh-insecure"])"
			if #shard.excalidraw.enabled {
				WHITEBOARD_COLLAB_SERVER_URL_BASE: "http://\(#config.metadata.name)-\(#shardName)-excalidraw.\(#config.metadata.namespace).svc:\(#shard.excalidraw.service.port)"
			}
			if #shard.etherpad.enabled {
				ETHERPAD_URL_BASE: "http://\(#config.metadata.name)-\(#shardName)-etherpad.\(#config.metadata.namespace).svc:\(#shard.etherpad.service.port)"
			}
		}
		if #shard.web.resolverIP != "" {
			NGINX_RESOLVER: #shard.web.resolverIP
		}
		for k, v in #shard.web.extraEnvs {
			"\(k)": v
		}
	}
}

#ShardWebService: corev1.#Service & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-web"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "web"
			"app.kubernetes.io/part-of":   #shardName
		}
		if len(#shard.web.service.annotations) > 0 {
			annotations: #shard.web.service.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #shard.web.service.type
		ports: [
			{
				name:       "http"
				protocol:   "TCP"
				port:       #shard.web.service.port
				targetPort: "http"
			},
		]
		if len(#shard.web.service.externalIPs) > 0 {
			externalIPs: #shard.web.service.externalIPs
		}
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "web"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
}

#ShardWebDeployment: appsv1.#Deployment & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-web"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "web"
			"app.kubernetes.io/part-of":   #shardName
		} & #shard.web.labels
		if len(#shard.web.annotations) > 0 {
			annotations: #shard.web.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #shard.web.replicaCount
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "web"
			"app.kubernetes.io/part-of":   #shardName
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "web"
					"app.kubernetes.io/part-of":   #shardName
				} & #config.global.podLabels & #shard.web.podLabels
				if len(#config.global.podAnnotations) > 0 || len(#shard.web.podAnnotations) > 0 {
					annotations: #config.global.podAnnotations & #shard.web.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#shard.imagePullSecrets) > 0 {
					imagePullSecrets: #shard.imagePullSecrets
				}
				serviceAccountName:           "\(#config.metadata.name)-\(#shardName)"
				automountServiceAccountToken: #shard.web.automountServiceAccountToken
				securityContext:              #shard.web.podSecurityContext
				volumes: [
					{
						name: "run"
						emptyDir: sizeLimit: "16Mi"
					},
					{
						name: "tmp"
						emptyDir: sizeLimit: "16Mi"
					},
				]
				containers: [
					{
						name: "web"
						if #shard.web.image.tag != "" {
							image: "\(#shard.web.image.repository):\(#shard.web.image.tag)"
						}
						if #shard.web.image.tag == "" {
							image: "\(#shard.web.image.repository):\(#shard.image.tag)"
						}
						if #shard.web.image.pullPolicy != "" {
							imagePullPolicy: #shard.web.image.pullPolicy
						}
						if #shard.web.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: #shard.web.securityContext
						envFrom: [
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-common"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-web"
							},
						]
						ports: [
							{
								name:          "http"
								containerPort: 8000
								protocol:      "TCP"
							},
						]
						livenessProbe:  #shard.web.livenessProbe
						readinessProbe: #shard.web.readinessProbe
						if #shard.web.resources != _|_ {
							resources: #shard.web.resources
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
						]
					},
				]
				if #shard.web.affinity != _|_ {
					affinity: #shard.web.affinity
				}
				if len(#shard.web.nodeSelector) > 0 {
					nodeSelector: #shard.web.nodeSelector
				}
				if len(#shard.web.tolerations) > 0 {
					tolerations: #shard.web.tolerations
				}
			}
		}
	}
}
