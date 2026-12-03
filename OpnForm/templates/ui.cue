package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#UIDeployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata:   #config.components.ui
	spec: appsv1.#DeploymentSpec & {
		if !#config.ui.autoscaling.enabled {
			replicas: #config.ui.replicaCount
		}
		selector: matchLabels: #config.components.ui.#LabelSelector
		template: {
			metadata: {
				labels: #config.components.ui.#LabelSelector
				if #config.podAnnotations != _|_ {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext:              #config.ui.podSecurityContext
				containers: [
					{
						name:            "client"
						image:           #config.ui.image.reference
						imagePullPolicy: #config.ui.image.pullPolicy
						ports: [
							{
								name:          "http"
								containerPort: 3000
								protocol:      "TCP"
							},
						]
						if len(#config.opnform.extraEnv) > 0 {
							env: #config.opnform.extraEnv
						}
						envFrom: [
							{configMapRef: name: #config.components.env.name},
							{secretRef: name: #config.#secretName},
							for src in #config.opnform.extraEnvFrom {src},
						]
						resources:       #config.ui.resources
						securityContext: #config.ui.securityContext
						if #config.ui.probes.startup.enabled {
							startupProbe: {
								tcpSocket: {
									port: "http"
								}
								initialDelaySeconds: #config.ui.probes.startup.initialDelaySeconds
								periodSeconds:       #config.ui.probes.startup.periodSeconds
								timeoutSeconds:      #config.ui.probes.startup.timeoutSeconds
								failureThreshold:    #config.ui.probes.startup.failureThreshold
							}
						}
						if #config.ui.probes.liveness.enabled {
							livenessProbe: {
								tcpSocket: {
									port: "http"
								}
								initialDelaySeconds: #config.ui.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.ui.probes.liveness.periodSeconds
								timeoutSeconds:      #config.ui.probes.liveness.timeoutSeconds
								failureThreshold:    #config.ui.probes.liveness.failureThreshold
							}
						}
						if #config.ui.probes.readiness.enabled {
							readinessProbe: {
								tcpSocket: {
									port: "http"
								}
								initialDelaySeconds: #config.ui.probes.readiness.initialDelaySeconds
								periodSeconds:       #config.ui.probes.readiness.periodSeconds
								timeoutSeconds:      #config.ui.probes.readiness.timeoutSeconds
								failureThreshold:    #config.ui.probes.readiness.failureThreshold
							}
						}
					},
				]
				nodeSelector: #config.nodeSelector
				tolerations:  #config.tolerations
				affinity:     #config.affinity
				if #config.imagePullSecrets != _|_ {
					imagePullSecrets: #config.imagePullSecrets
				}
			}
		}
	}
}

#UIService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata:   #config.components.ui
	spec: corev1.#ServiceSpec & {
		type:     corev1.#ServiceTypeClusterIP
		selector: #config.components.ui.#LabelSelector
		ports: [
			{
				port:       3000
				targetPort: 3000
				protocol:   "TCP"
				name:       "http"
			},
		]
	}
}
