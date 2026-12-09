// SPDX-License-Identifier: Apache-2.0

package templates

import (
	"list"
	"strings"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#RedisSubchartSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.#redisSubchartFullname)-auth"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "redis"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	type: "Opaque"
	stringData: {
		"redis-password": #config.#redisSubchartPasswordValue
	}
}

#RedisConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.#redisSubchartFullname)-config"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "redis"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	data: {
		"redis-standalone.conf": """
			bind 0.0.0.0
			protected-mode no
			port 6379
			dir /data
			appendonly yes
			save 900 1
			save 300 10
			save 60 10000
			"""
	}
}

#RedisHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.#redisSubchartFullname)-headless"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "redis-headless"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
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
			for k, v in #config.#selectorLabels {
				(k): v
			}
			"app.kubernetes.io/component": "redis"
		}
	}
}

#RedisClientService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.#redisSubchartFullname)-client"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "redis-client"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: "ClusterIP"
		ports: [
			{
				name:       "redis"
				port:       6379
				targetPort: "redis"
			},
		]
		selector: #config.#redisSelectorLabels
	}
}

#RedisStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	_isValkey: strings.Contains(strings.ToLower(#config.objectCache.redis.image.repository), "valkey")

	_serverBin: string
	_cliBin:    string
	if _isValkey {
		_serverBin: "valkey-server"
		_cliBin:    "valkey-cli"
	}
	if !_isValkey {
		_serverBin: "redis-server"
		_cliBin:    "redis-cli"
	}

	_redisPingCmd: string
	if #config.objectCache.redis.auth.enabled {
		_redisPingCmd: #"REDISCLI_AUTH="$REDIS_PASSWORD" VALKEYCLI_AUTH="$REDIS_PASSWORD" \#(_cliBin) -p 6379 ping | grep -qx PONG"#
	}
	if !#config.objectCache.redis.auth.enabled {
		_redisPingCmd: "\(_cliBin) -p 6379 ping | grep -qx PONG"
	}

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      #config.#redisSubchartFullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "redis"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.#redisSubchartFullname)-headless"
		replicas:    1
		selector: matchLabels: #config.#redisSelectorLabels
		template: {
			metadata: {
				labels: #config.#redisSelectorLabels
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext: {
					fsGroup: 999
					seccompProfile: type: "RuntimeDefault"
				}
				terminationGracePeriodSeconds: 60
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				containers: [
					{
						name:            "redis"
						image:           #config.objectCache.redis.image.reference
						imagePullPolicy: #config.objectCache.redis.image.pullPolicy
						command: [_serverBin]
						args: list.Concat([
							["/etc/redis/redis.conf"],
							if #config.objectCache.redis.auth.enabled {
								[
									"--requirepass",
									"$(REDIS_PASSWORD)",
								]
							},
						])
						ports: [
							{
								name:          "redis"
								containerPort: 6379
							},
						]
						if #config.objectCache.redis.auth.enabled {
							env: [
								{
									name: "REDIS_PASSWORD"
									valueFrom: secretKeyRef: {
										name: #config.#redisSecretName
										key:  #config.#redisSecretKey
									}
								},
							]
						}
						livenessProbe: {
							exec: command: ["sh", "-ec", _redisPingCmd]
							failureThreshold:    6
							initialDelaySeconds: 20
							periodSeconds:       15
							timeoutSeconds:      5
						}
						readinessProbe: {
							exec: command: ["sh", "-ec", _redisPingCmd]
							failureThreshold:    3
							initialDelaySeconds: 10
							periodSeconds:       10
							timeoutSeconds:      5
						}
						startupProbe: {
							exec: command: ["sh", "-ec", _redisPingCmd]
							failureThreshold:    30
							initialDelaySeconds: 5
							periodSeconds:       10
							timeoutSeconds:      5
						}
						securityContext: {
							allowPrivilegeEscalation: false
							capabilities: drop: ["ALL"]
							readOnlyRootFilesystem: false
							runAsGroup:             999
							runAsNonRoot:           true
							runAsUser:              999
						}
						if #config.objectCache.redis.resources != _|_ {
							resources: #config.objectCache.redis.resources
						}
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
				volumes: list.Concat([
					[
						{
							name: "config"
							configMap: name: "\(#config.#redisSubchartFullname)-config"
						},
					],
					if !#config.objectCache.redis.persistence.enabled {
						[
							{
								name:     "data"
								emptyDir: {}
							},
						]
					},
				])
			}
		}
		if #config.objectCache.redis.persistence.enabled {
			volumeClaimTemplates: [
				{
					metadata: {
						name: "data"
						labels: {
							for k, v in #config.#selectorLabels {
								(k): v
							}
							"app.kubernetes.io/component": "redis"
						}
					}
					spec: {
						accessModes: ["ReadWriteOnce"]
						if #config.objectCache.redis.persistence.storageClass != "" {
							storageClassName: #config.objectCache.redis.persistence.storageClass
						}
						resources: requests: storage: #config.objectCache.redis.persistence.size
					}
				},
			]
		}
	}
}
