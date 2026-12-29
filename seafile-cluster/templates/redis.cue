package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#RedisService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-redis"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "redis"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		selector: {
			app: "\(#config.metadata.name)-redis"
		}
		ports: [{
			name:       "redis"
			port:       6379
			targetPort: 6379
			protocol:   "TCP"
		}]
	}
}

#RedisStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-redis"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "redis"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.metadata.name)-redis"
		replicas:    1
		selector: matchLabels: {
			app: "\(#config.metadata.name)-redis"
		}
		template: {
			metadata: {
				labels: {
					app: "\(#config.metadata.name)-redis"
					if #config.podLabels != _|_ {
						for k, v in #config.podLabels {
							"\(k)": v
						}
					}
				}
			}
			spec: corev1.#PodSpec & {
				enableServiceLinks: false
				if #config.redis.serviceAccountName != "" {
					serviceAccountName: #config.redis.serviceAccountName
				}
				if #config.redis.serviceAccountName == "" && #config.serviceAccountName != _|_ {
					serviceAccountName: #config.serviceAccountName
				}
				if #config.automountServiceAccountToken != _|_ {
					automountServiceAccountToken: #config.automountServiceAccountToken
				}
				securityContext: {
					fsGroup:             999
					fsGroupChangePolicy: "OnRootMismatch"
					seccompProfile: type: "RuntimeDefault"
				}
				containers: [{
					name:            "redis"
					image:           #config.redis.image
					imagePullPolicy: "IfNotPresent"
					command: [
						"sh",
						"-c",
						"if [ -n \"$REDIS_PASSWORD\" ]; then exec valkey-server --appendonly yes --requirepass \"$REDIS_PASSWORD\"; else exec valkey-server --appendonly yes; fi",
					]
					ports: [{
						name:          "redis"
						containerPort: 6379
						protocol:      "TCP"
					}]
					env: [{
						name: "REDIS_PASSWORD"
						valueFrom: secretKeyRef: {
							name:     #config.#secretName
							key:      "REDIS_PASSWORD"
							optional: true
						}
					}]
					securityContext: {
						allowPrivilegeEscalation: false
						runAsNonRoot:             true
						runAsUser:                999
						runAsGroup:               999
						capabilities: drop: ["ALL"]
					}
					livenessProbe: {
						exec: command: ["sh", "-c", "if [ -n \"$REDIS_PASSWORD\" ]; then valkey-cli -a \"$REDIS_PASSWORD\" ping; else valkey-cli ping; fi"]
						initialDelaySeconds: 15
						periodSeconds:       10
						timeoutSeconds:      5
						failureThreshold:    5
					}
					readinessProbe: {
						exec: command: ["sh", "-c", "if [ -n \"$REDIS_PASSWORD\" ]; then valkey-cli -a \"$REDIS_PASSWORD\" ping; else valkey-cli ping; fi"]
						initialDelaySeconds: 5
						periodSeconds:       5
						timeoutSeconds:      3
						failureThreshold:    5
					}
					resources: #config.redis.resources
					volumeMounts: [{
						name:      "data"
						mountPath: "/data"
					}]
				}]
				if #config.nodeSelector != _|_ {
					nodeSelector: #config.nodeSelector
				}
				if #config.tolerations != _|_ {
					tolerations: #config.tolerations
				}
			}
		}
		volumeClaimTemplates: [{
			metadata: {
				name: "data"
			}
			spec: {
				accessModes: [corev1.#ReadWriteOnce]
				if #config.redis.persistence.storageClassName != "" {
					storageClassName: #config.redis.persistence.storageClassName
				}
				resources: requests: storage: #config.redis.persistence.size
			}
		}]
	}
}
