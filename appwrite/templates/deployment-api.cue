package templates

import (
	"list"
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#DeploymentAPI: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config._fullname)-api"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "api"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.api.replicaCount
		selector: matchLabels: #config._selectorLabels & {
			"app.kubernetes.io/component": "api"
		}
		template: {
			metadata: {
				labels: #config._selectorLabels & {
					"app.kubernetes.io/component": "api"
				}
				if len(#config.api.podAnnotations) > 0 {
					annotations: #config.api.podAnnotations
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
				initContainers:                #config._initContainers
				containers: [
					{
						name:            "api"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["php", "-e", "app/http.php", "-dopcache.preload=opcache.preload"]
						ports: [
							{
								name:          "http"
								containerPort: #config.api.containerPort
								protocol:      corev1.#ProtocolTCP
							},
						]
						env: list.Concat([
							[{name: "PORT", value: "\(#config.api.containerPort)"}],
							#config._commonEnv,
						])
						volumeMounts: #config._sharedVolumeMounts
						if #config.livenessProbe.enabled {
							livenessProbe: {
								httpGet: {
									path: "/v1/health/version"
									port: "http"
									httpHeaders: [{name: "Host", value: #config._domain}]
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
									path: "/v1/health/version"
									port: "http"
									httpHeaders: [{name: "Host", value: #config._domain}]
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
									path: "/v1/health/version"
									port: "http"
									httpHeaders: [{name: "Host", value: #config._domain}]
								}
								initialDelaySeconds: #config.startupProbe.initialDelaySeconds
								periodSeconds:       #config.startupProbe.periodSeconds
								timeoutSeconds:      #config.startupProbe.timeoutSeconds
								failureThreshold:    #config.startupProbe.failureThreshold
							}
						}
						securityContext: #config.securityContext
						if len(#config.api.resources) > 0 {
							resources: #config.api.resources
						}
					},
				]
				volumes: #config._sharedVolumes
				if len(#config.api.nodeSelector) > 0 {
					nodeSelector: #config.api.nodeSelector
				}
				if len(#config.api.nodeSelector) == 0 && len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.api.tolerations) > 0 {
					tolerations: #config.api.tolerations
				}
				if len(#config.api.tolerations) == 0 && len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if #config.api.affinity != _|_ {
					affinity: #config.api.affinity
				}
				if #config.api.affinity == _|_ && #config.affinity != _|_ {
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
