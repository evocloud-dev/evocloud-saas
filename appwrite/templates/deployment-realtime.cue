package templates

import (
	"list"
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#DeploymentRealtime: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config._fullname)-realtime"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "realtime"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.realtime.replicaCount
		selector: matchLabels: #config._selectorLabels & {
			"app.kubernetes.io/component": "realtime"
		}
		template: {
			metadata: {
				labels: #config._selectorLabels & {
					"app.kubernetes.io/component": "realtime"
				}
				if len(#config.realtime.podAnnotations) > 0 {
					annotations: #config.realtime.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:            #config._serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				initContainers:                #config._initContainersWithSchema
				containers: [
					{
						name:            "realtime"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["php", "-e", "app/realtime.php", "-dopcache.preload=opcache.preload"]
						ports: [
							{
								name:          "http"
								containerPort: #config.realtime.containerPort
								protocol:      corev1.#ProtocolTCP
							},
						]
						env: list.Concat([
							[{name: "PORT", value: "\(#config.realtime.containerPort)"}],
							#config._commonEnv,
						])
						volumeMounts: #config._sharedVolumeMounts
						if #config.livenessProbe.enabled {
							livenessProbe: {
								tcpSocket: port: "http"
								initialDelaySeconds: #config.livenessProbe.initialDelaySeconds
								periodSeconds:       #config.livenessProbe.periodSeconds
								timeoutSeconds:      #config.livenessProbe.timeoutSeconds
								failureThreshold:    #config.livenessProbe.failureThreshold
							}
						}
						if #config.readinessProbe.enabled {
							readinessProbe: {
								tcpSocket: port: "http"
								initialDelaySeconds: #config.readinessProbe.initialDelaySeconds
								periodSeconds:       #config.readinessProbe.periodSeconds
								timeoutSeconds:      #config.readinessProbe.timeoutSeconds
								failureThreshold:    #config.readinessProbe.failureThreshold
							}
						}
						if #config.startupProbe.enabled {
							startupProbe: {
								tcpSocket: port: "http"
								initialDelaySeconds: #config.startupProbe.initialDelaySeconds
								periodSeconds:       #config.startupProbe.periodSeconds
								timeoutSeconds:      #config.startupProbe.timeoutSeconds
								failureThreshold:    #config.startupProbe.failureThreshold
							}
						}
						securityContext: #config.securityContext
						if len(#config.realtime.resources) > 0 {
							resources: #config.realtime.resources
						}
					},
				]
				volumes: #config._sharedVolumes
				if len(#config.realtime.nodeSelector) > 0 {
					nodeSelector: #config.realtime.nodeSelector
				}
				if len(#config.realtime.nodeSelector) == 0 && len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.realtime.tolerations) > 0 {
					tolerations: #config.realtime.tolerations
				}
				if len(#config.realtime.tolerations) == 0 && len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if #config.realtime.affinity != _|_ {
					affinity: #config.realtime.affinity
				}
				if #config.realtime.affinity == _|_ && #config.affinity != _|_ {
					affinity: #config.affinity
				}
				if len(#config.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
			}
		}
	}
}
