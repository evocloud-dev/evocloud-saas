package templates

import (
	"crypto/sha256"
	"encoding/hex"
	"list"
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#RedisAuthSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-redis-auth"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "redis"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		if #config.redis.auth.password != "" {
			"redis-password": #config.redis.auth.password
		}
		if #config.redis.auth.password == "" {
			"redis-password": hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.metadata.name)/redis-password"))
		}
	}
}

#RedisConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-redis-config"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "redis"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	data: {
		"redis-standalone.conf": """
			bind 0.0.0.0
			port 6379
			dir /data
			appendonly yes
			"""
	}
}

#RedisHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-redis-headless"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "redis-headless"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		clusterIP:                corev1.#ClusterIPNone
		publishNotReadyAddresses: true
		ports: [
			{
				name:       "redis"
				port:       6379
				targetPort: "redis"
				protocol:   corev1.#ProtocolTCP
			},
		]
		selector: {
			"app.kubernetes.io/name":     "redis"
			"app.kubernetes.io/instance": #config.metadata.name
			"app.kubernetes.io/component": "redis"
		}
	}
}

#RedisClientService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-redis-client"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "redis-client"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		ports: [
			{
				name:       "redis"
				port:       6379
				targetPort: "redis"
				protocol:   corev1.#ProtocolTCP
			},
		]
		selector: {
			"app.kubernetes.io/name":     "redis"
			"app.kubernetes.io/instance": #config.metadata.name
			"app.kubernetes.io/component": "redis"
		}
	}
}

#RedisStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-redis"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "redis"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.metadata.name)-redis-headless"
		replicas:    1
		selector: matchLabels: {
			"app.kubernetes.io/name":     "redis"
			"app.kubernetes.io/instance": #config.metadata.name
			"app.kubernetes.io/component": "redis"
		}
		template: {
			metadata: {
				labels: {
			"app.kubernetes.io/name":     "redis"
			"app.kubernetes.io/instance": #config.metadata.name
					"app.kubernetes.io/component": "redis"
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:            #config._serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.redis.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				containers: [
					{
						name:            "redis"
						image:           #config.redis.image.reference
						imagePullPolicy: #config.redis.image.pullPolicy
						command: ["redis-server"]
						args: list.Concat([
							["/etc/redis/redis.conf"],
							if #config.redis.auth.enabled {
								["--requirepass", "$(REDIS_PASSWORD)"]
							},
							if !#config.redis.auth.enabled {
								[]
							},
							#config.redis.standalone.args,
						])
						ports: [
							{
								name:          "redis"
								containerPort: 6379
								protocol:      corev1.#ProtocolTCP
							},
						]
						if #config.redis.auth.enabled {
							env: [
								{
									name: "REDIS_PASSWORD"
									valueFrom: secretKeyRef: {
										name: "\(#config.metadata.name)-redis-auth"
										key:  "redis-password"
									}
								},
							]
						}
						livenessProbe: {
							exec: command: [
								"sh",
								"-ec",
								if #config.redis.auth.enabled {
									"REDISCLI_AUTH=\"$REDIS_PASSWORD\" redis-cli -p 6379 ping | grep -qx PONG"
								},
								if !#config.redis.auth.enabled {
									"redis-cli -p 6379 ping | grep -qx PONG"
								},
							]
							initialDelaySeconds: 20
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    6
						}
						readinessProbe: {
							exec: command: [
								"sh",
								"-ec",
								if #config.redis.auth.enabled {
									"REDISCLI_AUTH=\"$REDIS_PASSWORD\" redis-cli -p 6379 ping | grep -qx PONG"
								},
								if !#config.redis.auth.enabled {
									"redis-cli -p 6379 ping | grep -qx PONG"
								},
							]
							initialDelaySeconds: 5
							periodSeconds:       5
							timeoutSeconds:      5
							failureThreshold:    6
						}
						startupProbe: {
							exec: command: [
								"sh",
								"-ec",
								if #config.redis.auth.enabled {
									"REDISCLI_AUTH=\"$REDIS_PASSWORD\" redis-cli -p 6379 ping | grep -qx PONG"
								},
								if !#config.redis.auth.enabled {
									"redis-cli -p 6379 ping | grep -qx PONG"
								},
							]
							initialDelaySeconds: 5
							periodSeconds:       5
							timeoutSeconds:      5
							failureThreshold:    30
						}
						securityContext: #config.redis.securityContext
						if len(#config.redis.standalone.resources) > 0 {
							resources: #config.redis.standalone.resources
						}
						volumeMounts: [
							{name: "config", mountPath: "/etc/redis/redis.conf", subPath: "redis-standalone.conf"},
							{name: "data", mountPath: "/data"},
						]
					},
				]
				volumes: [
					{
						name: "config"
						configMap: name: "\(#config.metadata.name)-redis-config"
					},
					if !#config.redis.standalone.persistence.enabled {
						{name: "data", emptyDir: {}}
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
		if #config.redis.standalone.persistence.enabled {
			volumeClaimTemplates: [
				{
					metadata: name: "data"
					spec: {
						accessModes: #config.redis.standalone.persistence.accessModes
						if #config.redis.standalone.persistence.storageClass != "" {
							storageClassName: #config.redis.standalone.persistence.storageClass
						}
						resources: requests: storage: #config.redis.standalone.persistence.size
					}
				},
			]
		}
	}
}
