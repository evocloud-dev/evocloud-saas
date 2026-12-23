package templates

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#HAProxyStatefulSet: appsv1.#StatefulSet & {
	#config: #Config
	#cmData: {[string]: string}

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-haproxy"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "haproxy"
		} & #config.haproxy.labels
		if len(#config.haproxy.annotations) > 0 {
			annotations: #config.haproxy.annotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		replicas:            #config.haproxy.replicaCount
		podManagementPolicy: "Parallel"
		serviceName:         "\(#config.metadata.name)-haproxy-peers"
		selector: matchLabels: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "haproxy"
		}
		template: {
			metadata: {
				labels: {
					"app.kubernetes.io/name":      #config.metadata.name
					"app.kubernetes.io/component": "haproxy"
				} & #config.global.podLabels & #config.haproxy.podLabels
				annotations: {
					"checksum/config": hex.Encode(sha256.Sum256(json.Marshal(#cmData)))
				} & #config.global.podAnnotations & #config.haproxy.podAnnotations
			}
			spec: corev1.#PodSpec & {
				if len(#config.haproxy.image.pullSecrets) > 0 {
					imagePullSecrets: #config.haproxy.image.pullSecrets
				}
				if len(#config.haproxy.hostAliases) > 0 {
					hostAliases: #config.haproxy.hostAliases
				}
				if #config.serviceAccount.create && #config.serviceAccount.name != "" {
					serviceAccountName: #config.serviceAccount.name
				}
				if #config.serviceAccount.create && #config.serviceAccount.name == "" {
					serviceAccountName: #config.metadata.name
				}
				if !#config.serviceAccount.create && #config.serviceAccount.name != "" {
					serviceAccountName: #config.serviceAccount.name
				}
				if !#config.serviceAccount.create && #config.serviceAccount.name == "" {
					serviceAccountName: "default"
				}
				automountServiceAccountToken: #config.haproxy.automountServiceAccountToken
				securityContext:              #config.haproxy.podSecurityContext
				volumes: [
					{
						name: "config"
						configMap: {
							name: "\(#config.metadata.name)-haproxy"
						}
					},
					{
						name: "tmp"
						emptyDir: {
							sizeLimit: "16Mi"
						}
					},
					for v in #config.haproxy.extraVolumes {v},
				]
				containers: [
					{
						name:            "jitsi-scaler"
						image:           "\(#config.haproxy.image.repository):\(#config.haproxy.image.tag)"
						imagePullPolicy: #config.haproxy.image.pullPolicy
						securityContext: #config.haproxy.securityContext
						envFrom: [
							{
								configMapRef: {
									name: "\(#config.metadata.name)-haproxy"
								}
							},
						]
						ports: [
							{
								name:          "http"
								containerPort: #config.haproxy.service.port
								protocol:      "TCP"
							},
							{
								name:          "peers"
								containerPort: #config.haproxy.servicePeers.port
								protocol:      "TCP"
							},
						]
						livenessProbe:  #config.haproxy.livenessProbe
						readinessProbe: #config.haproxy.readinessProbe
						if #config.haproxy.resources != _|_ {
							resources: #config.haproxy.resources
						}
						volumeMounts: [
							{
								name:      "config"
								mountPath: "/usr/local/etc/haproxy/haproxy.cfg"
								subPath:   "haproxy.cfg"
							},
							{
								name:      "tmp"
								mountPath: "/tmp"
							},
							for vm in #config.haproxy.extraVolumeMounts {vm},
						]
					},
				]
				if #config.haproxy.affinity != _|_ {
					affinity: #config.haproxy.affinity
				}
				if len(#config.haproxy.nodeSelector) > 0 {
					nodeSelector: #config.haproxy.nodeSelector
				}
				if len(#config.haproxy.tolerations) > 0 {
					tolerations: #config.haproxy.tolerations
				}
			}
		}
	}
}
