// SPDX-License-Identifier: Apache-2.0

package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ValkeyAuthSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-valkey-auth"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "valkey"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.valkey.image.tag
			"app.kubernetes.io/managed-by": "timoni"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	type: "Opaque"
	stringData: {
		"valkey-password": #config.valkey.auth.aclUsers.default.password
	}
}

#ValkeyHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-valkey-headless"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "valkey"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.valkey.image.tag
			"app.kubernetes.io/managed-by": "timoni"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		clusterIP:                "None"
		publishNotReadyAddresses: true
		ports: [
			{
				name:       "valkey"
				port:       #config.valkey.service.port
				targetPort: "valkey"
			},
		]
		selector: {
			"app.kubernetes.io/name":      "valkey"
			"app.kubernetes.io/instance":  #config.metadata.name
			"app.kubernetes.io/component": "valkey"
		}
	}
}

#ValkeyService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-valkey"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "valkey"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.valkey.image.tag
			"app.kubernetes.io/managed-by": "timoni"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		type: "ClusterIP"
		ports: [
			{
				name:       "valkey"
				port:       #config.valkey.service.port
				targetPort: "valkey"
			},
			if #config.valkey.metrics.enabled {
				{
					name:       "metrics"
					port:       9121
					targetPort: "metrics"
				}
			},
		]
		selector: {
			"app.kubernetes.io/name":      "valkey"
			"app.kubernetes.io/instance":  #config.metadata.name
			"app.kubernetes.io/component": "valkey"
		}
	}
}

#ValkeyStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-valkey"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "valkey"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.valkey.image.tag
			"app.kubernetes.io/managed-by": "timoni"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		serviceName: "\(#config.metadata.name)-valkey-headless"
		if #config.valkey.replica.enabled {
			replicas: #config.valkey.replica.replicas
		}
		if !#config.valkey.replica.enabled {
			replicas: 1
		}
		selector: matchLabels: {
			"app.kubernetes.io/name":      "valkey"
			"app.kubernetes.io/instance":  #config.metadata.name
			"app.kubernetes.io/component": "valkey"
		}
		template: {
			metadata: labels: {
				"app.kubernetes.io/name":      "valkey"
				"app.kubernetes.io/instance":  #config.metadata.name
				"app.kubernetes.io/component": "valkey"
			}
			spec: {
				serviceAccountName:           "default"
				automountServiceAccountToken: false
				securityContext:              #config.valkey.podSecurityContext
				containers: [
					{
						name:            "valkey"
						image:           "\(#config.valkey.image.registry)/\(#config.valkey.image.repository):\(#config.valkey.image.tag)"
						imagePullPolicy: #config.valkey.image.pullPolicy
						command: [
							"sh",
							"-ec",
							if #config.valkey.auth.enabled {
								"exec valkey-server --port \(#config.valkey.service.port) --requirepass \"${VALKEY_PASSWORD}\""
							},
							if !#config.valkey.auth.enabled {
								"exec valkey-server --port \(#config.valkey.service.port)"
							},
						]
						ports: [
							{
								name:          "valkey"
								containerPort: #config.valkey.service.port
							},
						]
						if #config.valkey.auth.enabled {
							env: [
								{
									name: "VALKEY_PASSWORD"
									valueFrom: secretKeyRef: {
										name: "\(#config.metadata.name)-valkey-auth"
										key:  "valkey-password"
									}
								},
							]
						}
						livenessProbe: {
							exec: command: [
								"sh",
								"-ec",
								if #config.valkey.auth.enabled {
									"valkey-cli -p \(#config.valkey.service.port) -a \"${VALKEY_PASSWORD}\" ping | grep -q PONG"
								},
								if !#config.valkey.auth.enabled {
									"valkey-cli -p \(#config.valkey.service.port) ping | grep -q PONG"
								},
							]
							initialDelaySeconds: 15
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    5
						}
						readinessProbe: {
							exec: command: [
								"sh",
								"-ec",
								if #config.valkey.auth.enabled {
									"valkey-cli -p \(#config.valkey.service.port) -a \"${VALKEY_PASSWORD}\" ping | grep -q PONG"
								},
								if !#config.valkey.auth.enabled {
									"valkey-cli -p \(#config.valkey.service.port) ping | grep -q PONG"
								},
							]
							initialDelaySeconds: 5
							periodSeconds:       5
							timeoutSeconds:      3
							failureThreshold:    3
						}
						securityContext: #config.valkey.securityContext
						resources:       #config.valkey.resources
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/data"
							},
						]
					},
					if #config.valkey.metrics.enabled {
						{
							name:            "metrics"
							image:           "\(#config.valkey.metrics.exporter.image.registry)/\(#config.valkey.metrics.exporter.image.repository):\(#config.valkey.metrics.exporter.image.tag)"
							imagePullPolicy: "IfNotPresent"
							ports: [
								{
									name:          "metrics"
									containerPort: 9121
								},
							]
							env: [
								{
									name:  "REDIS_ADDR"
									value: "redis://127.0.0.1:\(#config.valkey.service.port)"
								},
								if #config.valkey.auth.enabled {
									{
										name: "REDIS_PASSWORD"
										valueFrom: secretKeyRef: {
											name: "\(#config.metadata.name)-valkey-auth"
											key:  "valkey-password"
										}
									}
								},
							]
							securityContext: #config.valkey.securityContext
						}
					},
				]
				if !#config.valkey.dataStorage.enabled {
					volumes: [
						{
							name: "data"
							emptyDir: {}
						},
					]
				}
			}
		}
		if #config.valkey.dataStorage.enabled {
			volumeClaimTemplates: [
				{
					metadata: {
						name: "data"
						labels: {
							"app.kubernetes.io/name":     "valkey"
							"app.kubernetes.io/instance": #config.metadata.name
						}
					}
					spec: {
						accessModes: ["ReadWriteOnce"]
						if #config.valkey.dataStorage.className != "" {
							storageClassName: #config.valkey.dataStorage.className
						}
						resources: requests: storage: #config.valkey.dataStorage.requestedSize
					}
				},
			]
		}
	}
}
