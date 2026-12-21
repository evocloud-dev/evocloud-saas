package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#PostgreSQL: {
	#config: #Config

	service: corev1.#Service & {
		apiVersion: "v1"
		kind:       "Service"
		metadata: {
			name:      "\(#config.metadata.name)-postgresql"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "postgresql"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: corev1.#ServiceSpec & {
			type: "ClusterIP"
			ports: [
				{
					name:       "tcp-postgresql"
					port:       #config.config.POSTGRES_PORT
					targetPort: "postgresql"
					protocol:   "TCP"
				},
			]
			selector: #config.selector.labels & {
				"app.kubernetes.io/component": "postgresql"
			}
		}
	}

	headlessService: corev1.#Service & {
		apiVersion: "v1"
		kind:       "Service"
		metadata: {
			name:      "\(#config.metadata.name)-postgresql-hl"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "postgresql"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: corev1.#ServiceSpec & {
			type:      "ClusterIP"
			clusterIP: "None"
			ports: [
				{
					name:       "tcp-postgresql"
					port:       #config.config.POSTGRES_PORT
					targetPort: "postgresql"
					protocol:   "TCP"
				},
			]
			selector: #config.selector.labels & {
				"app.kubernetes.io/component": "postgresql"
			}
		}
	}

	statefulSet: appsv1.#StatefulSet & {
		apiVersion: "apps/v1"
		kind:       "StatefulSet"
		metadata: {
			name:      "\(#config.metadata.name)-postgresql"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "postgresql"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: appsv1.#StatefulSetSpec & {
			serviceName: "\(#config.metadata.name)-postgresql-hl"
			replicas:    1
			selector: matchLabels: #config.selector.labels & {
				"app.kubernetes.io/component": "postgresql"
			}
			template: {
				metadata: {
					labels: #config.selector.labels & {
						"app.kubernetes.io/component": "postgresql"
					}
					annotations: {
						"seccomp.security.alpha.kubernetes.io/pod":           "runtime/default"
						"container.seccomp.security.alpha.kubernetes.io/pod": "runtime/default"
					}
				}
				spec: corev1.#PodSpec & {
					automountServiceAccountToken: false
					serviceAccountName:           #config.metadata.name
					securityContext: {
						fsGroup:             999
						fsGroupChangePolicy: "OnRootMismatch"
						seccompProfile: type: "RuntimeDefault"
					}
					if len(#config.imagePullSecrets) > 0 {
						imagePullSecrets: #config.imagePullSecrets
					}
					if len(#config.nodeSelector) > 0 {
						nodeSelector: #config.nodeSelector
					}
					if #config.affinity != _|_ {
						affinity: #config.affinity
					}
					if len(#config.tolerations) > 0 {
						tolerations: #config.tolerations
					}
					containers: [
						{
							name:            "postgresql"
							image:           "\(#config.postgresql.primary.image.repository):\(#config.postgresql.primary.image.tag)"
							imagePullPolicy: #config.postgresql.primary.image.pullPolicy
							ports: [
								{
									name:          "postgresql"
									containerPort: 5432
									protocol:      "TCP"
								},
							]
							env: [
								{
									name:  "POSTGRES_USER"
									value: #config.postgresql.auth.username
								},
								{
									name:  "POSTGRES_DB"
									value: #config.postgresql.auth.database
								},
								{
									name:  "PGDATA"
									value: "/var/lib/postgresql/data/pgdata"
								},
								{
									name: "POSTGRES_PASSWORD"
									valueFrom: secretKeyRef: {
										if #config.postgresql.auth.existingSecret != "" {
											name: #config.postgresql.auth.existingSecret
										}
										if #config.postgresql.auth.existingSecret == "" {
											name: "\(#config.metadata.name)-postgresql"
										}
										key: "POSTGRES_PASSWORD"
									}
								},
							]
							if #config.postgresql.healthCheck.enabled {
								startupProbe: {
									exec: command: [
										"sh",
										"-c",
										"pg_isready -U \"$POSTGRES_USER\" -d \"$POSTGRES_DB\"",
									]
									initialDelaySeconds: 5
									periodSeconds:       5
									timeoutSeconds:      #config.postgresql.healthCheck.timeoutSeconds
									failureThreshold:    24
								}
								readinessProbe: {
									exec: command: [
										"sh",
										"-c",
										"pg_isready -U \"$POSTGRES_USER\" -d \"$POSTGRES_DB\"",
									]
									initialDelaySeconds: #config.postgresql.healthCheck.initialDelaySeconds
									periodSeconds:       #config.postgresql.healthCheck.periodSeconds
									timeoutSeconds:      #config.postgresql.healthCheck.timeoutSeconds
									failureThreshold:    #config.postgresql.healthCheck.failureThreshold
								}
								livenessProbe: {
									exec: command: [
										"sh",
										"-c",
										"pg_isready -U \"$POSTGRES_USER\" -d \"$POSTGRES_DB\"",
									]
									initialDelaySeconds: #config.postgresql.healthCheck.initialDelaySeconds
									periodSeconds:       #config.postgresql.healthCheck.periodSeconds
									timeoutSeconds:      #config.postgresql.healthCheck.timeoutSeconds
									failureThreshold:    #config.postgresql.healthCheck.failureThreshold
								}
							}
							volumeMounts: [
								{
									name:      "data"
									mountPath: "/var/lib/postgresql/data"
								},
							]
							resources: #config.postgresql.primary.resources
							securityContext: {
								allowPrivilegeEscalation: false
								privileged:               false
								capabilities: {
									drop: ["ALL"]
									add:  ["CHOWN", "DAC_OVERRIDE", "FOWNER", "SETGID", "SETUID"]
								}
							}
						},
					]
					if !#config.postgresql.primary.persistence.enabled {
						volumes: [
							{
								name: "data"
								emptyDir: {}
							},
						]
					}
				}
			}
			if #config.postgresql.primary.persistence.enabled {
				volumeClaimTemplates: [
					{
						metadata: {
							name: "data"
							labels: #config.metadata.labels & {
								"app.kubernetes.io/component": "postgresql"
							}
						}
						spec: {
							accessModes: #config.postgresql.primary.persistence.accessModes
							if #config.postgresql.primary.persistence.storageClassName != "" {
								storageClassName: #config.postgresql.primary.persistence.storageClassName
							}
							resources: requests: storage: #config.postgresql.primary.persistence.size
						}
					},
				]
			}
		}
	}
}
