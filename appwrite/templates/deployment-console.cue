package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#DeploymentConsole: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config._fullname)-console"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "console"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		selector: matchLabels: #config._selectorLabels & {
			"app.kubernetes.io/component": "console"
		}
		template: {
			metadata: {
				labels: #config._selectorLabels & {
					"app.kubernetes.io/component": "console"
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:           #config._serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext: {
					seccompProfile: type: corev1.#SeccompProfileTypeRuntimeDefault
				}
				containers: [
					{
						name:            "console"
						image:           #config.console.image.reference
						imagePullPolicy: #config.console.image.pullPolicy
						ports: [
							{
								name:          "http"
								containerPort: #config.console.containerPort
								protocol:      corev1.#ProtocolTCP
							},
						]
						env: [
							{name: "PORT", value: "\(#config.console.containerPort)"},
							{name: "VITE_CONSOLE_PROFILE", value: "self-hosted"},
							{name: "APPWRITE_ENDPOINT_SAME_ORIGIN", value: "true"},
						]
						if #config.livenessProbe.enabled {
							livenessProbe: {
								httpGet: {
									path: "/"
									port: "http"
								}
								initialDelaySeconds: #config.livenessProbe.initialDelaySeconds
								periodSeconds:       #config.livenessProbe.periodSeconds
								timeoutSeconds:      #config.livenessProbe.timeoutSeconds
								failureThreshold:    #config.livenessProbe.failureThreshold
							}
						}
						if #config.readinessProbe.enabled {
							readinessProbe: {
								httpGet: {
									path: "/"
									port: "http"
								}
								initialDelaySeconds: #config.readinessProbe.initialDelaySeconds
								periodSeconds:       #config.readinessProbe.periodSeconds
								timeoutSeconds:      #config.readinessProbe.timeoutSeconds
								failureThreshold:    #config.readinessProbe.failureThreshold
							}
						}
						if #config.startupProbe.enabled {
							startupProbe: {
								httpGet: {
									path: "/"
									port: "http"
								}
								initialDelaySeconds: #config.startupProbe.initialDelaySeconds
								periodSeconds:       #config.startupProbe.periodSeconds
								timeoutSeconds:      #config.startupProbe.timeoutSeconds
								failureThreshold:    #config.startupProbe.failureThreshold
							}
						}
						securityContext: {
							allowPrivilegeEscalation: false
							capabilities: {
								drop: ["ALL"]
								add: ["CHOWN", "SETGID", "SETUID"]
							}
						}
						if len(#config.console.resources) > 0 {
							resources: #config.console.resources
						}
					},
				]
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if #config.affinity != _|_ {
					affinity: #config.affinity
				}
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
			}
		}
	}
}
