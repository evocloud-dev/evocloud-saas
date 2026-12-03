package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#NginxDeployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata:   #config.components.nginx
	spec: appsv1.#DeploymentSpec & {
		if !#config.nginx.autoscaling.enabled {
			replicas: #config.nginx.replicaCount
		}
		selector: matchLabels: #config.components.nginx.#LabelSelector
		template: {
			metadata: {
				labels: #config.components.nginx.#LabelSelector
				if #config.podAnnotations != _|_ {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext:              #config.podSecurityContext
				containers: [
					{
						name:            "nginx"
						image:           #config.nginx.image.reference
						imagePullPolicy: #config.nginx.image.pullPolicy
						ports: [
							{
								name:          "http"
								containerPort: 80
								protocol:      "TCP"
							},
						]
						env: [
							{
								name:  "NGINX_ENTRYPOINT_LOCAL_RESOLVERS"
								value: "1"
							},
						]
						volumeMounts: [
							{
								name:      "nginx-config"
								mountPath: "/etc/nginx/templates/default.conf.template"
								subPath:   "default.conf.template"
								readOnly:  true
							},
						]
						resources:       #config.nginx.resources
						securityContext: #config.securityContext
						if #config.nginx.probes.startup.enabled {
							startupProbe: {
								httpGet: {
									path: "/nginx-health"
									port: "http"
								}
								initialDelaySeconds: #config.nginx.probes.startup.initialDelaySeconds
								periodSeconds:       #config.nginx.probes.startup.periodSeconds
								timeoutSeconds:      #config.nginx.probes.startup.timeoutSeconds
								failureThreshold:    #config.nginx.probes.startup.failureThreshold
							}
						}
						if #config.nginx.probes.liveness.enabled {
							livenessProbe: {
								httpGet: {
									path: "/nginx-health"
									port: "http"
								}
								initialDelaySeconds: #config.nginx.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.nginx.probes.liveness.periodSeconds
								timeoutSeconds:      #config.nginx.probes.liveness.timeoutSeconds
								failureThreshold:    #config.nginx.probes.liveness.failureThreshold
							}
						}
						if #config.nginx.probes.readiness.enabled {
							readinessProbe: {
								httpGet: {
									path: "/nginx-health"
									port: "http"
								}
								initialDelaySeconds: #config.nginx.probes.readiness.initialDelaySeconds
								periodSeconds:       #config.nginx.probes.readiness.periodSeconds
								timeoutSeconds:      #config.nginx.probes.readiness.timeoutSeconds
								failureThreshold:    #config.nginx.probes.readiness.failureThreshold
							}
						}
					},
				]
				volumes: [
					{
						name: "nginx-config"
						configMap: {
							name: #config.components.nginxConfig.name
							items: [{
								key:  "default.conf.template"
								path: "default.conf.template"
							}]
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

#NginxService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata:   #config.components.nginx
	spec: corev1.#ServiceSpec & {
		type:     corev1.#ServiceTypeClusterIP
		selector: #config.components.nginx.#LabelSelector
		ports: [
			{
				port:       80
				targetPort: 80
				protocol:   "TCP"
				name:       "http"
			},
		]
	}
}
