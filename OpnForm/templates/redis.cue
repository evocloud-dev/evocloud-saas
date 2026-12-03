package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#RedisStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata:   #config.components.redis
	spec: appsv1.#StatefulSetSpec & {
		serviceName: #config.components.redisHeadless.name
		replicas:    1
		selector: matchLabels: #config.components.redis.#LabelSelector
		template: {
			metadata: labels: #config.components.redis.#LabelSelector
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext:              #config.redis.podSecurityContext
				containers: [
					{
						name:            "redis"
						image:           #config.redis.image.reference
						imagePullPolicy: #config.redis.image.pullPolicy
						ports: [
							{
								name:          "redis"
								containerPort: 6379
								protocol:      "TCP"
							},
						]
						if #config.redis.auth.enabled {
							env: [
								if #config.redis.auth.existingSecret == "" {
									{name: "REDIS_PASSWORD", value: #config.redis.auth.password}
								},
								if #config.redis.auth.existingSecret != "" {
									{
										name: "REDIS_PASSWORD"
										valueFrom: secretKeyRef: {
											name: #config.redis.auth.existingSecret
											key:  #config.redis.auth.existingSecretPasswordKey
										}
									}
								},
							]
							command: ["redis-server", "--requirepass", "$(REDIS_PASSWORD)"]
						}
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/data"
							},
						]
						resources:       #config.redis.resources
						securityContext: #config.redis.securityContext
						if #config.redis.probes.startup.enabled {
							startupProbe: {
								exec: {
									command: ["redis-cli", "ping"]
								}
								initialDelaySeconds: #config.redis.probes.startup.initialDelaySeconds
								periodSeconds:       #config.redis.probes.startup.periodSeconds
								timeoutSeconds:      #config.redis.probes.startup.timeoutSeconds
								failureThreshold:    #config.redis.probes.startup.failureThreshold
							}
						}
						if #config.redis.probes.liveness.enabled {
							livenessProbe: {
								exec: {
									command: ["redis-cli", "ping"]
								}
								initialDelaySeconds: #config.redis.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.redis.probes.liveness.periodSeconds
								timeoutSeconds:      #config.redis.probes.liveness.timeoutSeconds
								failureThreshold:    #config.redis.probes.liveness.failureThreshold
							}
						}
						if #config.redis.probes.readiness.enabled {
							readinessProbe: {
								exec: {
									command: ["redis-cli", "ping"]
								}
								initialDelaySeconds: #config.redis.probes.readiness.initialDelaySeconds
								periodSeconds:       #config.redis.probes.readiness.periodSeconds
								timeoutSeconds:      #config.redis.probes.readiness.timeoutSeconds
								failureThreshold:    #config.redis.probes.readiness.failureThreshold
							}
						}
					},
				]
			}
		}
		volumeClaimTemplates: [
			{
				metadata: name: "data"
				spec: corev1.#PersistentVolumeClaimSpec & {
					accessModes: ["ReadWriteOnce"]
					resources: requests: storage: #config.redis.standalone.persistence.size
					if #config.redis.standalone.persistence.storageClassName != "" {
						storageClassName: #config.redis.standalone.persistence.storageClassName
					}
				}
			},
		]
	}
}

// Normal ClusterIP Service for application client connections
#RedisService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata:   #config.components.redis
	spec: corev1.#ServiceSpec & {
		type:     corev1.#ServiceTypeClusterIP
		selector: #config.components.redis.#LabelSelector
		ports: [
			{
				port:       6379
				targetPort: 6379
				protocol:   "TCP"
				name:       "redis"
			},
		]
	}
}

// Headless Service for StatefulSet pod DNS and cluster management
#RedisHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata:   #config.components.redisHeadless
	spec: corev1.#ServiceSpec & {
		type:                     corev1.#ServiceTypeClusterIP
		clusterIP:                "None"
		publishNotReadyAddresses: true
		selector:                 #config.components.redis.#LabelSelector
		ports: [
			{
				port:       6379
				targetPort: 6379
				protocol:   "TCP"
				name:       "redis"
			},
		]
	}
}
