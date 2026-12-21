package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#RedisSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-redis"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis"
		}
	}
	type: "Opaque"
	stringData: {
		"redis-password": #config.redis.auth.password
	}
}

#RedisService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-redis"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis"
		}
	}
	spec: corev1.#ServiceSpec & {
		type: "ClusterIP"
		ports: [{
			name:       "redis"
			port:       6379
			targetPort: "redis"
			protocol:   "TCP"
		}]
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "redis"
		}
	}
}

#RedisHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-redis-headless"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis"
		}
	}
	spec: corev1.#ServiceSpec & {
		type:                     "ClusterIP"
		clusterIP:                "None"
		publishNotReadyAddresses: true
		ports: [{
			name:       "redis"
			port:       6379
			targetPort: "redis"
			protocol:   "TCP"
		}]
		selector: {
			#config.selector.labels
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
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "redis"
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.metadata.name)-redis-headless"
		replicas:    1
		selector: matchLabels: {
			#config.selector.labels
			"app.kubernetes.io/component": "redis"
		}
		template: {
			metadata: {
				labels: {
					#config.metadata.labels
					"app.kubernetes.io/component": "redis"
				}
			}
			spec: corev1.#PodSpec & {
				if #config.serviceAccount.create || #config.serviceAccount.name != "" {
					if #config.serviceAccount.name != "" {
						serviceAccountName: #config.serviceAccount.name
					}
					if #config.serviceAccount.name == "" {
						serviceAccountName: #config.metadata.name
					}
				}
				automountServiceAccountToken: false
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				securityContext: {
					fsGroup: 999
					seccompProfile: type: "RuntimeDefault"
				}
				containers: [{
					name:            "redis"
					image:           "\(#config.redis.image.repository):\(#config.redis.image.tag)"
					imagePullPolicy: #config.redis.image.pullPolicy
					command: ["sh", "-c"]
					if #config.redis.auth.enabled {
						args: ["""
							exec valkey-server --dir /data --appendonly yes --requirepass "$REDIS_PASSWORD" "$@"
							""", "--", for a in #config.redis.args {a}]
					}
					if !#config.redis.auth.enabled {
						args: ["""
							exec valkey-server --dir /data --appendonly yes "$@"
							""", "--", for a in #config.redis.args {a}]
					}
					if #config.redis.auth.enabled {
						env: [{
							name: "REDIS_PASSWORD"
							valueFrom: secretKeyRef: {
								if #config.redis.auth.existingSecret != "" {
									name: #config.redis.auth.existingSecret
								}
								if #config.redis.auth.existingSecret == "" {
									name: "\(#config.metadata.name)-redis"
								}
								key: #config.redis.auth.existingSecretPasswordKey
							}
						}]
					}
					ports: [{
						name:          "redis"
						containerPort: 6379
						protocol:      "TCP"
					}]
					livenessProbe: {
						tcpSocket: port: "redis"
						initialDelaySeconds: 20
						periodSeconds:       10
						timeoutSeconds:      5
						failureThreshold:    6
					}
					readinessProbe: {
						tcpSocket: port: "redis"
						initialDelaySeconds: 5
						periodSeconds:       10
						timeoutSeconds:      5
						failureThreshold:    6
					}
					resources: #config.redis.resources
					securityContext: {
						allowPrivilegeEscalation: false
						privileged:               false
						readOnlyRootFilesystem:   true
						runAsNonRoot:             true
						runAsUser:                999
						runAsGroup:               999
						capabilities: drop: ["ALL"]
					}
					volumeMounts: [{
						name:      "data"
						mountPath: "/data"
					}]
				}]
				if !#config.redis.persistence.enabled {
					volumes: [{
						name: "data"
						emptyDir: {}
					}]
				}
			}
		}
		if #config.redis.persistence.enabled {
			volumeClaimTemplates: [{
				metadata: name: "data"
				spec: {
					accessModes: #config.redis.persistence.accessModes
					if #config.redis.persistence.storageClass != "" {
						storageClassName: #config.redis.persistence.storageClass
					}
					resources: requests: storage: #config.redis.persistence.size
				}
			}]
		}
	}
}
