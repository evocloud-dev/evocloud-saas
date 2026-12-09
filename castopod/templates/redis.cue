package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#RedisSecret: corev1.#Secret & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config._redisSecretName
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		(#config._redisSecretKey): #config._redisPasswordValue
	}
}

#RedisConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config._redisFullname)-config"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	data: {
		"redis-standalone.conf": """
			bind 0.0.0.0
			protected-mode no
			port \(#config.redis.port)
			dir /data
			appendonly yes
			save 900 1
			save 300 10
			save 60 10000
			"""
	}
}

#RedisHeadlessService: corev1.#Service & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config._redisFullname)-headless"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis-headless"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		clusterIP:                "None"
		publishNotReadyAddresses: true
		ports: [
			{
				name:       "redis"
				port:       6379
				targetPort: "redis"
			},
		]
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "redis"
		}
	}
}

#RedisClientService: corev1.#Service & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config._redisFullname)-client"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis-client"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		ports: [
			{
				name:       "redis"
				port:       6379
				targetPort: "redis"
			},
		]
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "redis"
			"app.kubernetes.io/role":      "standalone"
		}
	}
}

#RedisStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	let _selectorLabels = {
		#config.selector.labels
		"app.kubernetes.io/component": "redis"
		"app.kubernetes.io/role":      "standalone"
	}

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      #config._redisFullname
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config._redisFullname)-headless"
		replicas:    1
		selector: matchLabels: _selectorLabels
		template: {
			metadata: {
				labels: _selectorLabels
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:            #config._serviceAccountName
				automountServiceAccountToken:  false
				securityContext:               #config.redis.podSecurityContext
				terminationGracePeriodSeconds: 60
				if #config.imagePullSecrets != _|_ {
					imagePullSecrets: #config.imagePullSecrets
				}
				if #config.nodeSelector != _|_ {
					nodeSelector: #config.nodeSelector
				}
				if #config.tolerations != _|_ {
					tolerations: #config.tolerations
				}
				containers: [
					{
						name:            "redis"
						image:           #config.redis.image.reference
						imagePullPolicy: #config.redis.image.pullPolicy
						command: ["redis-server"]
						args: [
							"/etc/redis/redis.conf",
							"--requirepass",
							"$(REDIS_PASSWORD)",
						]
						ports: [
							{
								name:          "redis"
								containerPort: 6379
							},
						]
						env: [
							{
								name: "REDIS_PASSWORD"
								valueFrom: secretKeyRef: {
									name: #config._redisSecretName
									key:  #config._redisSecretKey
								}
							},
						]
						livenessProbe: {
							exec: command: [
								"sh",
								"-ec",
								#"REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli -p 6379 ping | grep -qx PONG"#,
							]
							initialDelaySeconds: 20
							periodSeconds:       15
							timeoutSeconds:      5
							failureThreshold:    6
						}
						readinessProbe: {
							exec: command: [
								"sh",
								"-ec",
								#"REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli -p 6379 ping | grep -qx PONG"#,
							]
							initialDelaySeconds: 10
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    3
						}
						startupProbe: {
							exec: command: [
								"sh",
								"-ec",
								#"REDISCLI_AUTH="$REDIS_PASSWORD" redis-cli -p 6379 ping | grep -qx PONG"#,
							]
							initialDelaySeconds: 5
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    30
						}
						securityContext: #config.redis.securityContext
						resources:       #config.redis.resources
						volumeMounts: [
							{
								name:      "config"
								mountPath: "/etc/redis/redis.conf"
								subPath:   "redis-standalone.conf"
							},
							{
								name:      "data"
								mountPath: "/data"
							},
						]
					},
				]
				volumes: [
					{
						name: "config"
						configMap: name: "\(#config._redisFullname)-config"
					},
					if !#config.redis.persistence.enabled {
						{
							name: "data"
							emptyDir: {}
						}
					},
				]
			}
		}
		if #config.redis.persistence.enabled {
			volumeClaimTemplates: [
				{
					metadata: {
						name: "data"
						labels: {
							#config.selector.labels
							"app.kubernetes.io/component": "redis"
						}
					}
					spec: {
						accessModes: [#config.redis.persistence.accessMode]
						if #config.redis.persistence.storageClass != "" {
							storageClassName: #config.redis.persistence.storageClass
						}
						resources: requests: storage: #config.redis.persistence.size
					}
				},
			]
		}
	}
}
