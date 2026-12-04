package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#PostgreSQLStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata:   #config.components.db
	spec: appsv1.#StatefulSetSpec & {
		serviceName: #config.components.dbHeadless.name
		replicas:    1
		selector: matchLabels: #config.components.db.#LabelSelector
		template: {
			metadata: labels: #config.components.db.#LabelSelector
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext:              #config.postgresql.podSecurityContext
				containers: [
					{
						name:            "postgres"
						image:           #config.postgresql.image.reference
						imagePullPolicy: #config.postgresql.image.pullPolicy
						ports: [
							{
								name:          "postgres"
								containerPort: 5432
								protocol:      "TCP"
							},
						]
						env: [
							{name: "POSTGRES_DB", value: #config.postgresql.auth.database},
							{name: "POSTGRES_USER", value: #config.postgresql.auth.username},
							if #config.postgresql.auth.existingSecret == "" {
								{name: "POSTGRES_PASSWORD", value: #config.postgresql.auth.password}
							},
							if #config.postgresql.auth.existingSecret != "" {
								{
									name: "POSTGRES_PASSWORD"
									valueFrom: secretKeyRef: {
										name: #config.postgresql.auth.existingSecret
										key:  #config.postgresql.auth.existingSecretPasswordKey
									}
								}
							},
						]
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/var/lib/postgresql"
							},
						]
						resources:       #config.postgresql.resources
						securityContext: #config.postgresql.securityContext
						if #config.postgresql.probes.startup.enabled {
							startupProbe: {
								exec: {
									command: ["sh", "-c", "pg_isready -U \(#config.postgresql.auth.username) -d \(#config.postgresql.auth.database)"]
								}
								initialDelaySeconds: #config.postgresql.probes.startup.initialDelaySeconds
								periodSeconds:       #config.postgresql.probes.startup.periodSeconds
								timeoutSeconds:      #config.postgresql.probes.startup.timeoutSeconds
								failureThreshold:    #config.postgresql.probes.startup.failureThreshold
							}
						}
						if #config.postgresql.probes.liveness.enabled {
							livenessProbe: {
								exec: {
									command: ["sh", "-c", "pg_isready -U \(#config.postgresql.auth.username) -d \(#config.postgresql.auth.database)"]
								}
								initialDelaySeconds: #config.postgresql.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.postgresql.probes.liveness.periodSeconds
								timeoutSeconds:      #config.postgresql.probes.liveness.timeoutSeconds
								failureThreshold:    #config.postgresql.probes.liveness.failureThreshold
							}
						}
						if #config.postgresql.probes.readiness.enabled {
							readinessProbe: {
								exec: {
									command: ["sh", "-c", "pg_isready -U \(#config.postgresql.auth.username) -d \(#config.postgresql.auth.database)"]
								}
								initialDelaySeconds: #config.postgresql.probes.readiness.initialDelaySeconds
								periodSeconds:       #config.postgresql.probes.readiness.periodSeconds
								timeoutSeconds:      #config.postgresql.probes.readiness.timeoutSeconds
								failureThreshold:    #config.postgresql.probes.readiness.failureThreshold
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
					resources: requests: storage: #config.postgresql.standalone.persistence.size
					if #config.postgresql.standalone.persistence.storageClassName != "" {
						storageClassName: #config.postgresql.standalone.persistence.storageClassName
					}
				}
			},
		]
	}
}

// Normal ClusterIP Service for application client connections
#PostgreSQLService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata:   #config.components.db
	spec: corev1.#ServiceSpec & {
		type:     corev1.#ServiceTypeClusterIP
		selector: #config.components.db.#LabelSelector
		ports: [
			{
				port:       5432
				targetPort: 5432
				protocol:   "TCP"
				name:       "postgres"
			},
		]
	}
}

// Headless Service for StatefulSet pod DNS and cluster management
#PostgreSQLHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata:   #config.components.dbHeadless
	spec: corev1.#ServiceSpec & {
		type:                     corev1.#ServiceTypeClusterIP
		clusterIP:                "None"
		publishNotReadyAddresses: true
		selector:                 #config.components.db.#LabelSelector
		ports: [
			{
				port:       5432
				targetPort: 5432
				protocol:   "TCP"
				name:       "postgres"
			},
		]
	}
}
