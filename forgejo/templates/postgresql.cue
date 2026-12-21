package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#PostgreSQLSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-postgresql"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "postgresql"
		}
	}
	type: "Opaque"
	stringData: {
		POSTGRES_DB:       #config.postgresql.auth.database
		POSTGRES_USER:     #config.postgresql.auth.username
		POSTGRES_PASSWORD: #config.postgresql.auth.password
	}
}

#PostgreSQLService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-postgresql"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "postgresql"
		}
	}
	spec: corev1.#ServiceSpec & {
		type: "ClusterIP"
		ports: [{
			name:       "postgresql"
			port:       5432
			targetPort: "postgresql"
			protocol:   "TCP"
		}]
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "postgresql"
		}
	}
}

#PostgreSQLHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-postgresql-headless"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "postgresql"
		}
	}
	spec: corev1.#ServiceSpec & {
		type:                     "ClusterIP"
		clusterIP:                "None"
		publishNotReadyAddresses: true
		ports: [{
			name:       "postgresql"
			port:       5432
			targetPort: "postgresql"
			protocol:   "TCP"
		}]
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "postgresql"
		}
	}
}

#PostgreSQLStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-postgresql"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "postgresql"
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.metadata.name)-postgresql-headless"
		replicas:    1
		selector: matchLabels: {
			#config.selector.labels
			"app.kubernetes.io/component": "postgresql"
		}
		template: {
			metadata: {
				labels: {
					#config.metadata.labels
					"app.kubernetes.io/component": "postgresql"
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
					fsGroup: 70
					seccompProfile: type: "RuntimeDefault"
				}
				containers: [{
					name:            "postgresql"
					image:           "\(#config.postgresql.image.repository):\(#config.postgresql.image.tag)"
					imagePullPolicy: #config.postgresql.image.pullPolicy
					env: [
						{name: "POSTGRES_DB", value: #config.postgresql.auth.database},
						{name: "POSTGRES_USER", value: #config.postgresql.auth.username},
						{
							name: "POSTGRES_PASSWORD"
							valueFrom: secretKeyRef: {
								if #config.postgresql.auth.existingSecret != "" {
									name: #config.postgresql.auth.existingSecret
								}
								if #config.postgresql.auth.existingSecret == "" {
									name: "\(#config.metadata.name)-postgresql"
								}
								key: #config.postgresql.auth.existingSecretPasswordKey
							}
						},
						{name: "PGDATA", value: "/var/lib/postgresql/data/pgdata"},
					]
					ports: [{
						name:          "postgresql"
						containerPort: 5432
						protocol:      "TCP"
					}]
					livenessProbe: {
						exec: command: ["pg_isready", "-U", #config.postgresql.auth.username, "-d", #config.postgresql.auth.database]
						initialDelaySeconds: 30
						periodSeconds:       10
						timeoutSeconds:      5
						failureThreshold:    6
					}
					readinessProbe: {
						exec: command: ["pg_isready", "-U", #config.postgresql.auth.username, "-d", #config.postgresql.auth.database]
						initialDelaySeconds: 5
						periodSeconds:       10
						timeoutSeconds:      5
						failureThreshold:    6
					}
					resources: #config.postgresql.resources
					securityContext: {
						allowPrivilegeEscalation: false
						privileged:               false
						runAsNonRoot:             true
						runAsUser:                70
						runAsGroup:               70
						capabilities: drop: ["ALL"]
					}
					volumeMounts: [{
						name:      "data"
						mountPath: "/var/lib/postgresql/data"
					}]
				}]
				if !#config.postgresql.persistence.enabled {
					volumes: [{
						name: "data"
						emptyDir: {}
					}]
				}
			}
		}
		if #config.postgresql.persistence.enabled {
			volumeClaimTemplates: [{
				metadata: name: "data"
				spec: {
					accessModes: #config.postgresql.persistence.accessModes
					if #config.postgresql.persistence.storageClass != "" {
						storageClassName: #config.postgresql.persistence.storageClass
					}
					resources: requests: storage: #config.postgresql.persistence.size
				}
			}]
		}
	}
}
