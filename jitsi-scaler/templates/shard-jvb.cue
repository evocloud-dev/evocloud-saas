package templates

import (
	"list"
	"strings"
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ShardJVBSecret: corev1.#Secret & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-jvb-secret"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "jvb"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	type: "Opaque"
	stringData: {
		JVB_AUTH_USER:     #shard.jvb.xmpp.user
		JVB_AUTH_PASSWORD: #shard.jvb.xmpp.password
	}
}

#ShardJVBConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-jvb"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "jvb"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
	data: {
		COLIBRI_REST_ENABLED: "true"
		JVB_BREWERY_MUC:      #shard.jvb.breweryMuc
		if #shard.jvb.disableStun {
			JVB_DISABLE_STUN: "true"
		}
		if !#shard.jvb.disableStun {
			if #shard.turnHost != "" && #shard.coturn.enabled && #shard.jvb.useInternalStun {
				JVB_STUN_SERVERS: "\(#shard.turnHost):\(#shard.coturn.service.ports.turn)"
			}
			if !(#shard.turnHost != "" && #shard.coturn.enabled && #shard.jvb.useInternalStun) {
				if #shard.jvb.stunServers != "" {
					JVB_STUN_SERVERS: #shard.jvb.stunServers
				}
				if #shard.jvb.stunServers == "" {
					JVB_DISABLE_STUN: "true"
				}
			}
		}
		if #config.global.clusterDomain != "" {
			XMPP_SERVER: "\(#config.metadata.name)-\(#shardName)-prosody.\(#config.metadata.namespace).svc.\(#config.global.clusterDomain)"
		}
		if #config.global.clusterDomain == "" {
			XMPP_SERVER: "\(#config.metadata.name)-\(#shardName)-prosody.\(#config.metadata.namespace).svc"
		}
		if #shard.octo.enabled {
			ENABLE_OCTO:     "true"
			JVB_OCTO_REGION: "all"
		}
		for k, v in #shard.jvb.extraEnvs {
			"\(k)": v
		}
	}
}

#ShardJVBService: corev1.#Service & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-jvb"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "jvb"
			"app.kubernetes.io/part-of":   #shardName
		}
		if len(#shard.jvb.service.annotations) > 0 {
			annotations: #shard.jvb.service.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #shard.jvb.service.type
		ports: [
			for i in list.Range(0, #shard.jvb.portRangeSize, 1) {
				name:       "rtp-udp-\(i)"
				protocol:   "UDP"
				port:       #shard.jvb.UDPPort + i
				targetPort: "rtp-udp-\(i)"
			},
		]
		if len(#shard.jvb.service.externalIPs) > 0 {
			externalIPs: #shard.jvb.service.externalIPs
		}
		if #shard.jvb.service.type == "NodePort" || #shard.jvb.service.type == "LoadBalancer" {
			externalTrafficPolicy: #shard.jvb.service.externalTrafficPolicy
		}
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "jvb"
			"app.kubernetes.io/part-of":   #shardName
		}
	}
}

#ShardJVBDeployment: appsv1.#Deployment & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig
	#jvbIndex:  int

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-jvb-\(#jvbIndex)"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "jvb"
			"app.kubernetes.io/part-of":   #shardName
			instance:                      "\(#jvbIndex)"
		} & #shard.jvb.labels
		if len(#shard.jvb.annotations) > 0 {
			annotations: #shard.jvb.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #shard.jvb.replicaCount
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "jvb"
			"app.kubernetes.io/part-of":   #shardName
			instance:                      "\(#jvbIndex)"
		}
		if #shard.jvb.useHostPort {
			strategy: type: "Recreate"
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "jvb"
					"app.kubernetes.io/part-of":   #shardName
					instance:                      "\(#jvbIndex)"
				} & #config.global.podLabels & #shard.jvb.podLabels
				if len(#config.global.podAnnotations) > 0 || len(#shard.jvb.podAnnotations) > 0 {
					annotations: #config.global.podAnnotations & #shard.jvb.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#shard.imagePullSecrets) > 0 {
					imagePullSecrets: #shard.imagePullSecrets
				}
				serviceAccountName:           "\(#config.metadata.name)-\(#shardName)"
				automountServiceAccountToken: #shard.jvb.automountServiceAccountToken
				if !#shard.jvb.service.enabled || #shard.jvb.useHostPort || #shard.jvb.useHostNetwork {
					terminationGracePeriodSeconds: #shard.jvb.terminationGracePeriodSeconds
				}
				securityContext: #shard.jvb.podSecurityContext
				if #shard.jvb.useHostNetwork {
					hostNetwork: true
					dnsPolicy:   "ClusterFirstWithHostNet"
				}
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
						name: "jvb"
						if #shard.jvb.image.tag != "" {
							image: "\(#shard.jvb.image.repository):\(#shard.jvb.image.tag)"
						}
						if #shard.jvb.image.tag == "" {
							image: "\(#shard.jvb.image.repository):\(#shard.image.tag)"
						}
						if #shard.jvb.image.pullPolicy != "" {
							imagePullPolicy: #shard.jvb.image.pullPolicy
						}
						if #shard.jvb.image.pullPolicy == "" {
							imagePullPolicy: #shard.image.pullPolicy
						}
						securityContext: #shard.jvb.securityContext
						envFrom: [
							if #shard.jvb.xmpp.existingSecretName != "" {
								secretRef: name: #shard.jvb.xmpp.existingSecretName
							},
							if #shard.jvb.xmpp.existingSecretName == "" {
								secretRef: name: "\(#config.metadata.name)-\(#shardName)-jvb-secret"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-common"
							},
							{
								configMapRef: name: "\(#config.metadata.name)-\(#shardName)-jvb"
							},
						]
						env: [
							{
								name:  "JVB_PORT"
								value: "\(#shard.jvb.UDPPort+#jvbIndex)"
							},
							if len(#shard.jvb.publicIPs) > 0 {
								name:  "JVB_ADVERTISE_IPS"
								value: strings.Join(#shard.jvb.publicIPs, ",")
							},
							if len(#shard.jvb.publicIPs) == 0 && #shard.jvb.useNodeIP {
								name: "JVB_ADVERTISE_IPS"
								valueFrom: fieldRef: fieldPath: "status.hostIP"
							},
							if #shard.octo.enabled {
								name: "JVB_OCTO_BIND_ADDRESS"
								valueFrom: fieldRef: fieldPath: "status.podIP"
							},
							if #shard.octo.enabled {
								name: "JVB_OCTO_RELAY_ID"
								valueFrom: fieldRef: fieldPath: "status.podIP"
							},
						]
						ports: [
							{
								name:          "rtp-udp-\(#jvbIndex)"
								containerPort: #shard.jvb.UDPPort + #jvbIndex
								if #shard.jvb.useHostPort {
									hostPort: #shard.jvb.UDPPort + #jvbIndex
								}
								protocol: "UDP"
							},
							{
								name:          "http"
								containerPort: 8080
								protocol:      "TCP"
							},
						]
						livenessProbe:  #shard.jvb.livenessProbe
						readinessProbe: #shard.jvb.readinessProbe
						if !#shard.jvb.service.enabled || #shard.jvb.useHostPort || #shard.jvb.useHostNetwork {
							lifecycle: preStop: exec: command: [
								"/bin/sh",
								"-c",
								"""
									curl -sf -m 5 -XPOST http://localhost:8080/colibri/drain/enable || exit 0
									while :; do
									  m=$(curl -sf -m 5 http://localhost:8080/colibri/stats | jq -r '.mucs_joined' 2>/dev/null)
									  case "$m" in 0) exit 0 ;; esac
									  n=$(curl -sf -m 5 http://localhost:8080/colibri/stats | jq -r '.conferences' 2>/dev/null)
									  case "$n" in [1-9]*) ;; *) exit 0 ;; esac
									  sleep 10
									done
									""",
							]
						}
						if #shard.jvb.resources != _|_ {
							resources: #shard.jvb.resources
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
				if #shard.jvb.affinity != _|_ {
					affinity: #shard.jvb.affinity
				}
				if len(#shard.jvb.nodeSelector) > 0 {
					nodeSelector: #shard.jvb.nodeSelector
				}
				if len(#shard.jvb.tolerations) > 0 {
					tolerations: #shard.jvb.tolerations
				}
			}
		}
	}
}
