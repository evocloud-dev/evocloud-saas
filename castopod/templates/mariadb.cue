package templates

import (
	"crypto/sha256"
	"encoding/hex"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#MariaDBSecret: corev1.#Secret & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config._mariadbFullname)-auth"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		"mariadb-root-password":        #config._mariadbRootPasswordValue
		"mariadb-user-password":        #config._mariadbUserPasswordValue
		"mariadb-replication-password": #config._mariadbReplicationPasswordValue
	}
}

#MariaDBConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config._mariadbFullname)-config"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	data: {
		"my.cnf": #"""
			[mysqld]
			port = 3306
			bind-address = 0.0.0.0
			skip-name-resolve = ON
			"""#
	}
}

#MariaDBInitDBConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config._mariadbFullname)-initdb"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	data: {
		"00-bootstrap-users.sh": #"""
			#!/bin/sh
			set -eu

			mariadb --protocol=socket -uroot -p"${MARIADB_ROOT_PASSWORD}" <<EOSQL
			CREATE DATABASE IF NOT EXISTS `${MARIADB_DATABASE}`;
			CREATE USER IF NOT EXISTS '${MARIADB_USER}'@'%' IDENTIFIED BY '${MARIADB_PASSWORD}';
			GRANT ALL PRIVILEGES ON `${MARIADB_DATABASE}`.* TO '${MARIADB_USER}'@'%';
			FLUSH PRIVILEGES;
			EOSQL
			"""#
	}
}

#MariaDBHeadlessService: corev1.#Service & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config._mariadbFullname)-headless"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		clusterIP:                "None"
		publishNotReadyAddresses: true
		ports: [
			{
				name:       "mariadb"
				port:       3306
				targetPort: "mariadb"
			},
		]
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "mariadb"
			"app.kubernetes.io/role":      "standalone"
		}
	}
}

#MariaDBService: corev1.#Service & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      #config._mariadbFullname
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		ports: [
			{
				name:       "mariadb"
				port:       3306
				targetPort: "mariadb"
			},
		]
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "mariadb"
			"app.kubernetes.io/role":      "standalone"
		}
	}
}

#MariaDBStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	let _configChecksum = hex.Encode(sha256.Sum256(#MariaDBConfigMap.data["my.cnf"]))
	let _selectorLabels = {
		#config.selector.labels
		"app.kubernetes.io/component": "mariadb"
		"app.kubernetes.io/role":      "standalone"
	}

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      #config._mariadbFullname
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config._mariadbFullname)-headless"
		replicas:    1
		selector: matchLabels: _selectorLabels
		template: {
			metadata: {
				labels: _selectorLabels
				annotations: {
					"checksum/config": _configChecksum
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:            #config._serviceAccountName
				securityContext:               #config.mariadb.podSecurityContext
				terminationGracePeriodSeconds: 120
				if #config.imagePullSecrets != _|_ {
					imagePullSecrets: #config.imagePullSecrets
				}
				if #config.nodeSelector != _|_ {
					nodeSelector: #config.nodeSelector
				}
				if #config.tolerations != _|_ {
					tolerations: #config.tolerations
				}
				containers: [
					{
						name:            "mariadb"
						image:           #config.mariadb.image.reference
						imagePullPolicy: #config.mariadb.image.pullPolicy
						command: [
							"sh",
							"-ec",
							#"""
								cp /config/my.cnf /etc/mysql/conf.d/zz-chart.cnf
								cat > /etc/mysql/conf.d/zz-role.cnf <<EOF
								[mysqld]
								server_id = 1
								read_only = OFF
								EOF
								exec docker-entrypoint.sh mariadbd
								"""#,
						]
						ports: [
							{
								name:          "mariadb"
								containerPort: 3306
							},
						]
						env: [
							{
								name: "MARIADB_ROOT_PASSWORD"
								valueFrom: secretKeyRef: {
									name: #config._dbSecretName
									key:  "mariadb-root-password"
								}
							},
							{
								name:  "MARIADB_ROOT_HOST"
								value: "%"
							},
							{
								name:  "MARIADB_DATABASE"
								value: #config.mariadb.auth.database
							},
							{
								name:  "MARIADB_USER"
								value: #config.mariadb.auth.username
							},
							{
								name: "MARIADB_PASSWORD"
								valueFrom: secretKeyRef: {
									name: #config._dbSecretName
									key:  #config._dbSecretPasswordKey
								}
							},
							{
								name:  "REPLICATION_USERNAME"
								value: ""
							},
							{
								name: "REPLICATION_PASSWORD"
								valueFrom: secretKeyRef: {
									name: #config._dbSecretName
									key:  "mariadb-replication-password"
								}
							},
						]
						livenessProbe: {
							exec: command: [
								"sh",
								"-ec",
								#"mariadb-admin ping -h 127.0.0.1 -P 3306 -uroot --password="${MARIADB_ROOT_PASSWORD}""#,
							]
							initialDelaySeconds: 60
							periodSeconds:       20
							timeoutSeconds:      5
							failureThreshold:    6
						}
						readinessProbe: {
							exec: command: [
								"sh",
								"-ec",
								#"mariadb-admin ping -h 127.0.0.1 -P 3306 -uroot --password="${MARIADB_ROOT_PASSWORD}""#,
							]
							initialDelaySeconds: 20
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    6
						}
						startupProbe: {
							exec: command: [
								"sh",
								"-ec",
								#"mariadb-admin ping -h 127.0.0.1 -P 3306 -uroot --password="${MARIADB_ROOT_PASSWORD}""#,
							]
							initialDelaySeconds: 10
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    60
						}
						securityContext: #config.mariadb.securityContext
						resources:       #config.mariadb.resources
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/var/lib/mysql"
								subPath:   "mysql"
							},
							{
								name:      "config"
								mountPath: "/config"
							},
							{
								name:      "mariadb-conf"
								mountPath: "/etc/mysql/conf.d"
							},
							{
								name:      "initdb"
								mountPath: "/docker-entrypoint-initdb.d"
							},
						]
					},
				]
				volumes: [
					{
						name: "mariadb-conf"
						emptyDir: {}
					},
					{
						name: "config"
						configMap: name: "\(#config._mariadbFullname)-config"
					},
					{
						name: "initdb"
						projected: {
							defaultMode: 0o755
							sources: [
								{
									configMap: name: "\(#config._mariadbFullname)-initdb"
								},
							]
						}
					},
					if !#config.mariadb.persistence.enabled {
						{
							name: "data"
							emptyDir: {}
						}
					},
				]
			}
		}
		if #config.mariadb.persistence.enabled {
			volumeClaimTemplates: [
				{
					metadata: {
						name: "data"
						labels: {
							#config.selector.labels
							"app.kubernetes.io/component": "mariadb"
						}
					}
					spec: {
						accessModes: [#config.mariadb.persistence.accessMode]
						if #config.mariadb.persistence.storageClass != "" {
							storageClassName: #config.mariadb.persistence.storageClass
						}
						resources: requests: storage: #config.mariadb.persistence.size
					}
				},
			]
		}
	}
}
