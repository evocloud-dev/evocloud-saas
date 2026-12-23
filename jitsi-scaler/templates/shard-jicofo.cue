package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ShardJicofoSecret: corev1.#Secret & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-jicofo-secret"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "jicofo"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	type: "Opaque"
	stringData: {
		JICOFO_AUTH_PASSWORD: #shard.jicofo.xmpp.password
	}
}

#ShardJicofoConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-jicofo"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "jicofo"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		JICOFO_ENABLE_REST: "true"
		JVB_BREWERY_MUC:    #shard.jvb.breweryMuc
		if #config.global.clusterDomain != "" {
			XMPP_SERVER: "\(#config.metadata.name)-\(#shardName)-prosody.\(#config.metadata.namespace).svc.\(#config.global.clusterDomain)"
		}
		if #config.global.clusterDomain == "" {
			XMPP_SERVER: "\(#config.metadata.name)-\(#shardName)-prosody.\(#config.metadata.namespace).svc"
		}
		if #shard.octo.enabled {
			ENABLE_OCTO:                    "true"
			OCTO_BRIDGE_SELECTION_STRATEGY: "RegionBasedBridgeSelectionStrategy"
		}
		for k, v in #shard.jicofo.extraEnvs {
			"\(k)": v
		}
	}
}

#ShardJicofoDeployment: appsv1.#Deployment & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-jicofo"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "jicofo"
			"app.kubernetes.io/part-of":   #shardName
		} & #shard.jicofo.labels
		if len(#shard.jicofo.annotations) > 0 {
			annotations: #shard.jicofo.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "jicofo"
			"app.kubernetes.io/part-of":   #shardName
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "jicofo"
					"app.kubernetes.io/part-of":   #shardName
				} & #config.global.podLabels & #shard.jicofo.podLabels
				if len(#config.global.podAnnotations) > 0 || len(#shard.jicofo.podAnnotations) > 0 {
					annotations: #config.global.podAnnotations & #shard.jicofo.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#shard.imagePullSecrets) > 0 {
					imagePullSecrets: #shard.imagePullSecrets
				}
				serviceAccountName:           "\(#config.metadata.name)-\(#shardName)"
				automountServiceAccountToken: #shard.jicofo.automountServiceAccountToken
				securityContext:              #shard.jicofo.podSecurityContext
				volumes: [
					{
						name: "run"
						emptyDir: sizeLimit: "32Mi"
					},
					{
						name: "tmp"
						emptyDir: sizeLimit: "16Mi"
					},
				]
				containers: [
					{
						name: "jicofo"
						if #shard.jicofo.image.tag != "" {
							image: "\(#shard.jicofo.image.repository):\(#shard.jicofo.image.tag)"
						}
						if #shard.jicofo.image.tag == "" {
							image: "\(#shard.jicofo.image.repository):\(#shard.image.tag)"
						}
						if #shard.jicofo.image.pullPolicy != "" {
							imagePullPolicy: #shard.jicofo.image.pullPolicy
						}
						if #shard.jicofo.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: #shard.jicofo.securityContext
						envFrom: [
							if #shard.jicofo.xmpp.existingSecretName != "" {
								secretRef: name: #shard.jicofo.xmpp.existingSecretName
							},
							if #shard.jicofo.xmpp.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-jicofo-secret"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-common"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-jicofo"
							},
						]
						ports: [
							{
								name:          "http"
								containerPort: 8888
								protocol:      "TCP"
							},
						]
						livenessProbe:  #shard.jicofo.livenessProbe
						readinessProbe: #shard.jicofo.readinessProbe
						if #shard.jicofo.resources != _|_ {
							resources: #shard.jicofo.resources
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
				if #shard.jicofo.affinity != _|_ {
					affinity: #shard.jicofo.affinity
				}
				if len(#shard.jicofo.nodeSelector) > 0 {
					nodeSelector: #shard.jicofo.nodeSelector
				}
				if len(#shard.jicofo.tolerations) > 0 {
					tolerations: #shard.jicofo.tolerations
				}
			}
		}
	}
}
