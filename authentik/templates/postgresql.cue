package templates

import (
	"list"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
	networkingv1 "k8s.io/api/networking/v1"
	policyv1 "k8s.io/api/policy/v1"
)

#PostgreSQLNetworkPolicy: networkingv1.#NetworkPolicy & {
	#config: #Config

	apiVersion: "networking.k8s.io/v1"
	kind:       "NetworkPolicy"
	metadata: {
		name: "\(#config.metadata.name)-postgresql"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "primary"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: networkingv1.#NetworkPolicySpec & {
		podSelector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": "primary"
		}
		policyTypes: ["Ingress", "Egress"]
		egress: [{}]
		ingress: [{
			ports: [{
				port: 5432
			}]
		}]
	}
}

#PostgreSQLPDB: policyv1.#PodDisruptionBudget & {
	#config: #Config

	apiVersion: "policy/v1"
	kind:       "PodDisruptionBudget"
	metadata: {
		name: "\(#config.metadata.name)-postgresql"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "primary"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: policyv1.#PodDisruptionBudgetSpec & {
		maxUnavailable: 1
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": "primary"
		}
	}
}

#PostgreSQLServiceAccount: corev1.#ServiceAccount & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name: "\(#config.metadata.name)-postgresql"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/part-of": "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	automountServiceAccountToken: false
}

#PostgreSQLSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name: "\(#config.metadata.name)-postgresql"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/part-of": "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	type: "Opaque"
	stringData: {
		"postgres-password": #config.postgresql.auth.postgresPassword
		if #config.postgresql.auth.password != "" {
			password: #config.postgresql.auth.password
		}
		if #config.postgresql.auth.password == "" {
			password: #config.authentik.postgresql.password
		}
	}
}

#PostgreSQLConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name: "\(#config.metadata.name)-postgresql-configuration"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "primary"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	data: {
		"postgresql.conf": #config.postgresql.primary.configuration
		"pg_hba.conf":     #config.postgresql.primary.pgHbaConfiguration
	}
}

#PostgreSQLExtendedConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name: "\(#config.metadata.name)-postgresql-extended-configuration"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "primary"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	data: {
		"override.conf": #config.postgresql.primary.extendedConfiguration
	}
}

#PostgreSQLHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name: "\(#config.metadata.name)-postgresql-hl"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "primary"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type:                     "ClusterIP"
		clusterIP:                "None"
		publishNotReadyAddresses: true
		ports: [{
			name:       "tcp-postgresql"
			port:       5432
			targetPort: "tcp-postgresql"
		}]
		selector: #config.selector.labels & {
			"app.kubernetes.io/component": "primary"
		}
	}
}

#PostgreSQLService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name: "\(#config.metadata.name)-postgresql"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "primary"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: "ClusterIP"
		ports: [{
			name:       "tcp-postgresql"
			port:       5432
			targetPort: "tcp-postgresql"
		}]
		selector: #config.selector.labels & {
			"app.kubernetes.io/component": "primary"
		}
	}
}

#PostgreSQLStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name: "\(#config.metadata.name)-postgresql"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "primary"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		replicas:    1
		serviceName: "\(#config.metadata.name)-postgresql-hl"
		updateStrategy: {
			type: "RollingUpdate"
			rollingUpdate: {}
		}
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": "primary"
		}
		template: {
			metadata: {
				name: "\(#config.metadata.name)-postgresql"
				labels: #config.metadata.labels & #config.selector.labels & {
					"app.kubernetes.io/component": "primary"
					"app.kubernetes.io/part-of":   "authentik"
					for k, v in #config.global.additionalLabels {
						(k): v
					}
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:           "\(#config.metadata.name)-postgresql"
				automountServiceAccountToken: false
				affinity: {
					podAntiAffinity: preferredDuringSchedulingIgnoredDuringExecution: [{
						weight: 1
						podAffinityTerm: {
							labelSelector: matchLabels: #config.selector.labels & {
								"app.kubernetes.io/component": "primary"
							}
							topologyKey: "kubernetes.io/hostname"
						}
					}]
				}
				securityContext: {
					fsGroup:             1001
					fsGroupChangePolicy: "Always"
					supplementalGroups: []
					sysctls: []
				}
				hostNetwork: false
				hostIPC:     false
				containers: [
					corev1.#Container & {
						name:            "postgresql"
						image:           "\(#config.postgresql.image.registry)/\(#config.postgresql.image.repository):\(#config.postgresql.image.tag)"
						imagePullPolicy: #config.postgresql.image.pullPolicy
						securityContext: {
							allowPrivilegeEscalation: false
							capabilities: drop: ["ALL"]
							privileged:             false
							readOnlyRootFilesystem: true
							runAsGroup:             1001
							runAsNonRoot:           true
							runAsUser:              1001
							seccompProfile: type: "RuntimeDefault"
							for k, v in #config.postgresql.primary.containerSecurityContext if k != "allowPrivilegeEscalation" && k != "capabilities" && k != "privileged" && k != "readOnlyRootFilesystem" && k != "runAsGroup" && k != "runAsNonRoot" && k != "runAsUser" && k != "seccompProfile" {
								(k): v
							}
						}
						args: #config.postgresql.primary.args
						env: list.Concat([
							[
								{name: "BITNAMI_DEBUG", value: "false"},
								{name: "POSTGRESQL_PORT_NUMBER", value: "5432"},
								{name: "POSTGRESQL_VOLUME_DIR", value: "/bitnami/postgresql"},
								{name: "OPENSSL_FIPS", value: "yes"},
								{name: "OPENSSL_FIPS_PROVIDER_PATH", value: "/etc/ssl/provider_fips.cnf"},
								{name: "PGDATA", value: "/bitnami/postgresql/data"},
								{name: "POSTGRES_USER", value: #config.postgresql.auth.username},
								{name: "POSTGRES_PASSWORD_FILE", value: "/opt/bitnami/postgresql/secrets/password"},
								{name: "POSTGRES_POSTGRES_PASSWORD_FILE", value: "/opt/bitnami/postgresql/secrets/postgres-password"},
								{name: "POSTGRES_DATABASE", value: #config.postgresql.auth.database},
								{name: "POSTGRESQL_ENABLE_LDAP", value: "no"},
								{name: "POSTGRESQL_ENABLE_TLS", value: "no"},
								{name: "POSTGRESQL_LOG_HOSTNAME", value: "false"},
								{name: "POSTGRESQL_LOG_CONNECTIONS", value: "false"},
								{name: "POSTGRESQL_LOG_DISCONNECTIONS", value: "false"},
								{name: "POSTGRESQL_PGAUDIT_LOG_CATALOG", value: "off"},
								{name: "POSTGRESQL_CLIENT_MIN_MESSAGES", value: "error"},
								{name: "POSTGRESQL_SHARED_PRELOAD_LIBRARIES", value: "pgaudit"},
							],
							#config.postgresql.primary.extraEnvVars,
						])
						ports: [{
							name:          "tcp-postgresql"
							containerPort: 5432
						}]
						livenessProbe: {
							failureThreshold:    6
							initialDelaySeconds: 30
							periodSeconds:       10
							successThreshold:    1
							timeoutSeconds:      5
							exec: command: [
								"/bin/sh",
								"-ec",
								"exec pg_isready -U \"\(#config.postgresql.auth.username)\" -d \"dbname=\(#config.postgresql.auth.database)\" -h 127.0.0.1 -p 5432\n",
							]
						}
						readinessProbe: {
							failureThreshold:    6
							initialDelaySeconds: 5
							periodSeconds:       10
							successThreshold:    1
							timeoutSeconds:      5
							exec: command: [
								"/bin/sh",
								"-ec",
								"exec pg_isready -U \"\(#config.postgresql.auth.username)\" -d \"dbname=\(#config.postgresql.auth.database)\" -h 127.0.0.1 -p 5432\n[ -f /opt/bitnami/postgresql/tmp/.initialized ] || [ -f /bitnami/postgresql/.initialized ]\n",
							]
						}
						resources: #config.postgresql.primary.resources
						volumeMounts: list.Concat([
							[
								{name: "empty-dir", mountPath: "/tmp", subPath: "tmp-dir"},
								{name: "empty-dir", mountPath: "/opt/bitnami/postgresql/conf", subPath: "app-conf-dir"},
								{name: "empty-dir", mountPath: "/opt/bitnami/postgresql/tmp", subPath: "app-tmp-dir"},
								{name: "postgresql-extended-config", mountPath: "/bitnami/postgresql/conf/conf.d/"},
								{name: "postgresql-password", mountPath: "/opt/bitnami/postgresql/secrets/"},
								{name: "dshm", mountPath: "/dev/shm"},
								{name: "data", mountPath: "/bitnami/postgresql"},
								{name: "postgresql-config", mountPath: "/bitnami/postgresql/conf"},
							],
							#config.postgresql.primary.extraVolumeMounts,
						])
					},
				]
				volumes: list.Concat([
					[
						{name: "empty-dir", emptyDir: {}},
						{name: "postgresql-config", configMap: name: "\(#config.metadata.name)-postgresql-configuration"},
						{name: "postgresql-extended-config", configMap: name: "\(#config.metadata.name)-postgresql-extended-configuration"},
						{
							name: "postgresql-password"
							secret: {
								if #config.postgresql.auth.existingSecret != "" {
									secretName: #config.postgresql.auth.existingSecret
								}
								if #config.postgresql.auth.existingSecret == "" {
									secretName: "\(#config.metadata.name)-postgresql"
								}
							}
						},
						{name: "dshm", emptyDir: medium: "Memory"},
					],
					if !#config.postgresql.primary.persistence.enabled {
						[{name: "data", emptyDir: {}}]
					},
					if #config.postgresql.primary.persistence.enabled {[]},
					#config.postgresql.primary.extraVolumes,
				])
			}
		}
		if #config.postgresql.primary.persistence.enabled {
			volumeClaimTemplates: [{
				apiVersion: "v1"
				kind:       "PersistentVolumeClaim"
				metadata: name: "data"
				spec: {
					accessModes: #config.postgresql.primary.persistence.accessModes
					if #config.postgresql.primary.persistence.storageClass != "" {
						storageClassName: #config.postgresql.primary.persistence.storageClass
					}
					resources: requests: storage: #config.postgresql.primary.persistence.size
				}
			}]
		}
	}
}
