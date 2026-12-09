package templates

import (
	"crypto/sha256"
	"encoding/hex"
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#MariaDBSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb-auth"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "mariadb"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		if #config.mariadb.auth.rootPassword != "" {
			"mariadb-root-password": #config.mariadb.auth.rootPassword
		}
		if #config.mariadb.auth.rootPassword == "" {
			"mariadb-root-password": hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.metadata.name)/mariadb-root-password"))
		}
		if #config.mariadb.auth.password != "" {
			"mariadb-user-password": #config.mariadb.auth.password
		}
		if #config.mariadb.auth.password == "" {
			"mariadb-user-password": hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.metadata.name)/mariadb-user-password"))
		}
	}
}

#MariaDBConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb-config"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "mariadb"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	data: {
		"my.cnf": """
			[mysqld]
			port = 3306
			bind-address = 0.0.0.0
			skip-name-resolve = ON
			\(#config.mariadb.config.myCnf)
			"""
	}
}

#MariaDBInitDBConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb-initdb"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "mariadb"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	data: {
		"00-bootstrap-users.sh": """
			#!/bin/sh
			set -eu

			mariadb --protocol=socket -uroot -p"${MARIADB_ROOT_PASSWORD}" <<EOSQL
			CREATE DATABASE IF NOT EXISTS \\`${MARIADB_DATABASE}\\`;
			CREATE USER IF NOT EXISTS '${MARIADB_USER}'@'%' IDENTIFIED BY '${MARIADB_PASSWORD}';
			GRANT ALL PRIVILEGES ON \\`${MARIADB_DATABASE}\\`.* TO '${MARIADB_USER}'@'%';
			FLUSH PRIVILEGES;
			EOSQL
			"""
	}
}

#MariaDBHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb-headless"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "mariadb"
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
				name:       "mariadb"
				port:       3306
				targetPort: "mariadb"
				protocol:   corev1.#ProtocolTCP
			},
		]
		selector: {
			"app.kubernetes.io/name":     "mariadb"
			"app.kubernetes.io/instance": #config.metadata.name
			"app.kubernetes.io/component": "mariadb"
		}
	}
}

#MariaDBService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "mariadb"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		ports: [
			{
				name:       "mariadb"
				port:       3306
				targetPort: "mariadb"
				protocol:   corev1.#ProtocolTCP
			},
		]
		selector: {
			"app.kubernetes.io/name":     "mariadb"
			"app.kubernetes.io/instance": #config.metadata.name
			"app.kubernetes.io/component": "mariadb"
		}
	}
}

#MariaDBStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "mariadb"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.metadata.name)-mariadb-headless"
		replicas:    1
		selector: matchLabels: {
			"app.kubernetes.io/name":     "mariadb"
			"app.kubernetes.io/instance": #config.metadata.name
			"app.kubernetes.io/component": "mariadb"
		}
		template: {
			metadata: {
				labels: {
			"app.kubernetes.io/name":     "mariadb"
			"app.kubernetes.io/instance": #config.metadata.name
					"app.kubernetes.io/component": "mariadb"
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:            #config._serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.mariadb.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				containers: [
					{
						name:            "mariadb"
						image:           #config.mariadb.image.reference
						imagePullPolicy: #config.mariadb.image.pullPolicy
						command: [
							"sh",
							"-ec",
							"""
							cp /config/my.cnf /etc/mysql/conf.d/zz-chart.cnf
							cat > /etc/mysql/conf.d/zz-role.cnf <<EOF
							[mysqld]
							server_id = 1
							read_only = OFF
							EOF
							exec docker-entrypoint.sh mariadbd
							""",
						]
						ports: [
							{
								name:          "mariadb"
								containerPort: 3306
								protocol:      corev1.#ProtocolTCP
							},
						]
						env: [
							{
								name: "MARIADB_ROOT_PASSWORD"
								valueFrom: secretKeyRef: {
									name: "\(#config.metadata.name)-mariadb-auth"
									key:  "mariadb-root-password"
								}
							},
							{name: "MARIADB_ROOT_HOST", value: "%"},
							{name: "MARIADB_DATABASE", value: #config.mariadb.auth.database},
							{name: "MARIADB_USER", value: #config.mariadb.auth.username},
							{
								name: "MARIADB_PASSWORD"
								valueFrom: secretKeyRef: {
									name: "\(#config.metadata.name)-mariadb-auth"
									key:  "mariadb-user-password"
								}
							},
						]
						livenessProbe: {
							exec: command: ["sh", "-ec", "mariadb-admin --protocol=socket -uroot -p\"$MARIADB_ROOT_PASSWORD\" ping"]
							initialDelaySeconds: 30
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    6
						}
						readinessProbe: {
							exec: command: ["sh", "-ec", "mariadb-admin --protocol=socket -uroot -p\"$MARIADB_ROOT_PASSWORD\" ping"]
							initialDelaySeconds: 10
							periodSeconds:       5
							timeoutSeconds:      5
							failureThreshold:    6
						}
						startupProbe: {
							exec: command: ["sh", "-ec", "mariadb-admin --protocol=socket -uroot -p\"$MARIADB_ROOT_PASSWORD\" ping"]
							initialDelaySeconds: 10
							periodSeconds:       5
							timeoutSeconds:      5
							failureThreshold:    30
						}
						securityContext: #config.mariadb.securityContext
						if len(#config.mariadb.standalone.resources) > 0 {
							resources: #config.mariadb.standalone.resources
						}
						volumeMounts: [
							{name: "data", mountPath: "/var/lib/mysql", subPath: "data"},
							{name: "config", mountPath: "/config"},
							{name: "mariadb-conf", mountPath: "/etc/mysql/conf.d"},
							{name: "initdb", mountPath: "/docker-entrypoint-initdb.d"},
						]
					},
				]
				volumes: [
					{name: "mariadb-conf", emptyDir: {}},
					{
						name: "config"
						configMap: name: "\(#config.metadata.name)-mariadb-config"
					},
					{
						name: "initdb"
						configMap: {
							name:        "\(#config.metadata.name)-mariadb-initdb"
							defaultMode: 493 // 0755
						}
					},
					if !#config.mariadb.standalone.persistence.enabled {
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
		if #config.mariadb.standalone.persistence.enabled {
			volumeClaimTemplates: [
				{
					metadata: name: "data"
					spec: {
						accessModes: #config.mariadb.standalone.persistence.accessModes
						if #config.mariadb.standalone.persistence.storageClass != "" {
							storageClassName: #config.mariadb.standalone.persistence.storageClass
						}
						resources: requests: storage: #config.mariadb.standalone.persistence.size
					}
				},
			]
		}
	}
}
