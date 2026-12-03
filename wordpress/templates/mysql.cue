// SPDX-License-Identifier: Apache-2.0

package templates

import (
	"list"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

_mysqlMyCnf: """
	[mysqld]
	port = 3306
	bind-address = 0.0.0.0
	mysqlx = 0
	skip-name-resolve = ON
	"""

#MySQLSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-mysql-auth"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "mysql"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	type: "Opaque"
	stringData: {
		"mysql-root-password":        #config.#mysqlRootPasswordValue
		"mysql-user-password":        #config.#databasePasswordValue
		"mysql-replication-password": #config.#mysqlReplicationPasswordValue
	}
}

#MySQLConfigMap: timoniv1.#ImmutableConfig & {
	#config: #Config
	#Kind:   timoniv1.#ConfigMapKind
	#Suffix: "-mysql-config"
	#Meta: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "mysql"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	#Data: {
		"my.cnf": _mysqlMyCnf
	}
}

#MySQLInitDBConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-mysql-initdb"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "mysql"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	data: {
		"00-bootstrap-users.sh": #"""
			#!/bin/sh
			set -eu

			MYSQL_PWD="${MYSQL_ROOT_PASSWORD}" mysql --protocol=socket -uroot <<EOSQL
			CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
			CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
			GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
			FLUSH PRIVILEGES;
			EOSQL
			"""#
	}
}

#MySQLHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-mysql-headless"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "mysql"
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
				name:       "mysql"
				port:       3306
				targetPort: "mysql"
			},
		]
		selector: #config.#mysqlSelectorLabels
	}
}

#MySQLService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-mysql"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "mysql"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: "ClusterIP"
		ports: [
			{
				name:       "mysql"
				port:       3306
				targetPort: "mysql"
			},
		]
		selector: #config.#mysqlSelectorLabels
	}
}

#MySQLStatefulSet: appsv1.#StatefulSet & {
	#config: #Config
	#cmName: string

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-mysql"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "mysql"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.metadata.name)-mysql-headless"
		replicas:    1
		selector: matchLabels: #config.#mysqlSelectorLabels
		template: {
			metadata: {
				labels: #config.#mysqlSelectorLabels
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext: {
					fsGroup:             999
					fsGroupChangePolicy: "OnRootMismatch"
					seccompProfile: type: "RuntimeDefault"
				}
				terminationGracePeriodSeconds: 120
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				containers: [
					{
						name:            "mysql"
						image:           #config.mysql.image.reference
						imagePullPolicy: #config.mysql.image.pullPolicy
						command: [
							"sh",
							"-ec",
							"""
								cp /config/my.cnf /etc/mysql/conf.d/zz-chart.cnf
								cat > /etc/mysql/conf.d/zz-role.cnf <<EOF
								[mysqld]
								server_id = 1
								read_only = OFF
								super_read_only = OFF
								EOF
								exec docker-entrypoint.sh mysqld
								""",
						]
						ports: [
							{
								name:          "mysql"
								containerPort: 3306
							},
						]
						env: [
							{
								name: "MYSQL_ROOT_PASSWORD"
								valueFrom: secretKeyRef: {
									name: "\(#config.metadata.name)-mysql-auth"
									key:  "mysql-root-password"
								}
							},
							{
								name:  "MYSQL_ROOT_HOST"
								value: "%"
							},
							{
								name:  "MYSQL_DATABASE"
								value: #config.mysql.auth.database
							},
							{
								name:  "MYSQL_USER"
								value: #config.mysql.auth.username
							},
							{
								name: "MYSQL_PASSWORD"
								valueFrom: secretKeyRef: {
									name: "\(#config.metadata.name)-mysql-auth"
									key:  "mysql-user-password"
								}
							},
							{
								name:  "REPLICATION_USERNAME"
								value: ""
							},
							{
								name: "REPLICATION_PASSWORD"
								valueFrom: secretKeyRef: {
									name: "\(#config.metadata.name)-mysql-auth"
									key:  "mysql-replication-password"
								}
							},
						]
						livenessProbe: {
							exec: command: [
								"sh",
								"-ec",
								#"MYSQL_PWD="${MYSQL_ROOT_PASSWORD}" mysqladmin ping -h 127.0.0.1 -P 3306 -uroot"#,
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
								#"MYSQL_PWD="${MYSQL_ROOT_PASSWORD}" mysqladmin ping -h 127.0.0.1 -P 3306 -uroot"#,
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
								#"MYSQL_PWD="${MYSQL_ROOT_PASSWORD}" mysqladmin ping -h 127.0.0.1 -P 3306 -uroot"#,
							]
							initialDelaySeconds: 10
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    60
						}
						securityContext: {
							allowPrivilegeEscalation: false
							capabilities: drop: ["ALL"]
							readOnlyRootFilesystem: false
							runAsGroup:             999
							runAsNonRoot:           true
							runAsUser:              999
						}
						if #config.mysql.primary.resources != _|_ {
							resources: #config.mysql.primary.resources
						}
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/var/lib/mysql"
							},
							{
								name:      "config"
								mountPath: "/config"
							},
							{
								name:      "mysql-conf"
								mountPath: "/etc/mysql/conf.d"
							},
							{
								name:      "initdb"
								mountPath: "/docker-entrypoint-initdb.d"
							},
						]
					},
				]
				volumes: list.Concat([
					[
						{
							name:     "mysql-conf"
							emptyDir: {}
						},
						{
							name: "config"
							configMap: name: #cmName
						},
						{
							name: "initdb"
							projected: {
								defaultMode: 493 // 0755
								sources: [
									{
										configMap: name: "\(#config.metadata.name)-mysql-initdb"
									},
								]
							}
						},
					],
					if !#config.mysql.primary.persistence.enabled {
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
		if #config.mysql.primary.persistence.enabled {
			volumeClaimTemplates: [
				{
					metadata: {
						name: "data"
						labels: {
							for k, v in #config.#selectorLabels {
								(k): v
							}
							"app.kubernetes.io/component": "mysql"
						}
					}
					spec: {
						accessModes: ["ReadWriteOnce"]
						if #config.mysql.primary.persistence.storageClass != "" {
							storageClassName: #config.mysql.primary.persistence.storageClass
						}
						resources: requests: storage: #config.mysql.primary.persistence.size
					}
				},
			]
		}
	}
}
