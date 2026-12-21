package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Kokoro: {
	#config: #Config

	service: corev1.#Service & {
		apiVersion: "v1"
		kind:       "Service"
		metadata: {
			name:      "\(#config.metadata.name)-kokoro"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "kokoro"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: corev1.#ServiceSpec & {
			type: #config.kokoro.service.type
			selector: #config.selector.labels & {
				"app.kubernetes.io/component": "kokoro"
			}
			ports: [
				{
					name:       "http"
					port:       #config.kokoro.service.port
					targetPort: "http"
					protocol:   "TCP"
				},
			]
		}
	}

	deployment: appsv1.#Deployment & {
		apiVersion: "apps/v1"
		kind:       "Deployment"
		metadata: {
			name:      "\(#config.metadata.name)-kokoro"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "kokoro"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: appsv1.#DeploymentSpec & {
			replicas: #config.kokoro.replicaCount
			selector: matchLabels: #config.selector.labels & {
				"app.kubernetes.io/component": "kokoro"
			}
			template: {
				metadata: {
					labels: #config.selector.labels & {
						"app.kubernetes.io/component": "kokoro"
					}
					annotations: {
						"seccomp.security.alpha.kubernetes.io/pod":           "runtime/default"
						"container.seccomp.security.alpha.kubernetes.io/pod": "runtime/default"
					}
				}
				spec: corev1.#PodSpec & {
					terminationGracePeriodSeconds: 30
					automountServiceAccountToken:  false
					serviceAccountName:            #config.metadata.name
					securityContext: {
						seccompProfile: type: "RuntimeDefault"
					}
					if len(#config.imagePullSecrets) > 0 {
						imagePullSecrets: #config.imagePullSecrets
					}
					if len(#config.nodeSelector) > 0 {
						nodeSelector: #config.nodeSelector
					}
					if #config.affinity != _|_ {
						affinity: #config.affinity
					}
					if len(#config.tolerations) > 0 {
						tolerations: #config.tolerations
					}
					containers: [
						{
							name:            "kokoro"
							image:           "\(#config.kokoro.image.repository):\(#config.kokoro.image.tag)"
							imagePullPolicy: #config.kokoro.image.pullPolicy
							ports: [
								{
									name:          "http"
									containerPort: 8880
									protocol:      "TCP"
								},
							]
							if #config.kokoro.healthCheck.enabled {
								startupProbe: {
									httpGet: {
										path: #config.kokoro.healthCheck.path
										port: "http"
									}
									initialDelaySeconds: 10
									periodSeconds:       10
									timeoutSeconds:      #config.kokoro.healthCheck.timeoutSeconds
									failureThreshold:    18
								}
								readinessProbe: {
									httpGet: {
										path: #config.kokoro.healthCheck.path
										port: "http"
									}
									initialDelaySeconds: #config.kokoro.healthCheck.initialDelaySeconds
									periodSeconds:       #config.kokoro.healthCheck.periodSeconds
									timeoutSeconds:      #config.kokoro.healthCheck.timeoutSeconds
									failureThreshold:    #config.kokoro.healthCheck.failureThreshold
								}
								livenessProbe: {
									httpGet: {
										path: #config.kokoro.healthCheck.path
										port: "http"
									}
									initialDelaySeconds: #config.kokoro.healthCheck.initialDelaySeconds
									periodSeconds:       #config.kokoro.healthCheck.periodSeconds
									timeoutSeconds:      #config.kokoro.healthCheck.timeoutSeconds
									failureThreshold:    #config.kokoro.healthCheck.failureThreshold
								}
							}
							resources: #config.kokoro.resources
							securityContext: {
								allowPrivilegeEscalation: false
								privileged:               false
								capabilities: drop: ["ALL"]
							}
						},
					]
				}
			}
		}
	}
}
