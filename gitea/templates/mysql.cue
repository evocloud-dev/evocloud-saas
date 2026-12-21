// SPDX-License-Identifier: Apache-2.0

package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#MysqlAuthSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-mysql-auth"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "mysql"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.mysql.image.tag
			"app.kubernetes.io/managed-by": "timoni"
			"app.kubernetes.io/part-of":    "helmforge"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	type: "Opaque"
	stringData: {
		"mysql-root-password":        #config.mysql.auth.rootPassword
		"mysql-user-password":        #config.mysql.auth.password
		"mysql-replication-password": #config.mysql.auth.replicationPassword
	}
}

#MysqlConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-mysql-config"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "mysql"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.mysql.image.tag
			"app.kubernetes.io/managed-by": "timoni"
			"app.kubernetes.io/part-of":    "helmforge"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	data: {
		"my.cnf": """
			[mysqld]
			port = 3306
			bind-address = 0.0.0.0
			mysqlx = 0
			skip-name-resolve = ON
			"""
	}
}

#MysqlInitdbConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-mysql-initdb"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "mysql"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.mysql.image.tag
			"app.kubernetes.io/managed-by": "timoni"
			"app.kubernetes.io/part-of":    "helmforge"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	data: {
		"00-bootstrap-users.sh": """
			#!/bin/sh
			set -eu

			mysql --protocol=socket -uroot -p"${MYSQL_ROOT_PASSWORD}" <<EOSQL
			CREATE DATABASE IF NOT EXISTS \\`${MYSQL_DATABASE}\\`;
			CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
			GRANT ALL PRIVILEGES ON \\`${MYSQL_DATABASE}\\`.* TO '${MYSQL_USER}'@'%';
			FLUSH PRIVILEGES;
			EOSQL
			"""
	}
}

#MysqlHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-mysql-headless"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "mysql"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.mysql.image.tag
			"app.kubernetes.io/managed-by": "timoni"
			"app.kubernetes.io/part-of":    "helmforge"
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
				name:       "mysql"
				port:       3306
				targetPort: "mysql"
			},
		]
		selector: {
			"app.kubernetes.io/name":      "mysql"
			"app.kubernetes.io/instance":  #config.metadata.name
			"app.kubernetes.io/component": "mysql"
			"app.kubernetes.io/part-of":   "mysql"
			"app.kubernetes.io/role":      #config.mysql.architecture
		}
	}
}

#MysqlService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-mysql"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "mysql"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.mysql.image.tag
			"app.kubernetes.io/managed-by": "timoni"
			"app.kubernetes.io/part-of":    "helmforge"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		type: "ClusterIP"
		ports: [
			{
				name:       "mysql"
				port:       3306
				targetPort: "mysql"
			},
		]
		selector: {
			"app.kubernetes.io/name":      "mysql"
			"app.kubernetes.io/instance":  #config.metadata.name
			"app.kubernetes.io/component": "mysql"
			"app.kubernetes.io/part-of":   "mysql"
			"app.kubernetes.io/role":      #config.mysql.architecture
		}
	}
}

#MysqlStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-mysql"
		namespace: #config.metadata.namespace
		labels: {
			"app.kubernetes.io/name":       "mysql"
			"app.kubernetes.io/instance":   #config.metadata.name
			"app.kubernetes.io/version":    #config.mysql.image.tag
			"app.kubernetes.io/managed-by": "timoni"
			"app.kubernetes.io/part-of":    "helmforge"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		serviceName: "\(#config.metadata.name)-mysql-headless"
		replicas:    1
		selector: matchLabels: {
			"app.kubernetes.io/name":      "mysql"
			"app.kubernetes.io/instance":  #config.metadata.name
			"app.kubernetes.io/component": "mysql"
			"app.kubernetes.io/part-of":   "mysql"
			"app.kubernetes.io/role":      #config.mysql.architecture
		}
		template: {
			metadata: labels: {
				"app.kubernetes.io/name":      "mysql"
				"app.kubernetes.io/instance":  #config.metadata.name
				"app.kubernetes.io/component": "mysql"
				"app.kubernetes.io/part-of":   "mysql"
				"app.kubernetes.io/role":      #config.mysql.architecture
			}
			spec: {
				serviceAccountName:           "default"
				automountServiceAccountToken: false
				securityContext:              #config.mysql.podSecurityContext
				terminationGracePeriodSeconds: 120
				containers: [
					{
						name:            "mysql"
						image:           "\(#config.mysql.image.repository):\(#config.mysql.image.tag)"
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
								"MYSQL_PWD=\"${MYSQL_ROOT_PASSWORD}\" mysqladmin ping -h 127.0.0.1 -P 3306 -uroot",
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
								"MYSQL_PWD=\"${MYSQL_ROOT_PASSWORD}\" mysqladmin ping -h 127.0.0.1 -P 3306 -uroot",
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
								"MYSQL_PWD=\"${MYSQL_ROOT_PASSWORD}\" mysqladmin ping -h 127.0.0.1 -P 3306 -uroot",
							]
							initialDelaySeconds: 10
							periodSeconds:       10
							timeoutSeconds:      5
							failureThreshold:    60
						}
						securityContext: #config.mysql.securityContext
						resources:       #config.mysql.primary.resources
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
				volumes: [
					if !#config.mysql.primary.persistence.enabled {
						{
							name: "data"
							emptyDir: {}
						}
					},
					{
						name: "mysql-conf"
						emptyDir: {}
					},
					{
						name: "config"
						configMap: name: "\(#config.metadata.name)-mysql-config"
					},
					{
						name: "initdb"
						projected: {
							defaultMode: 0o755
							sources: [
								{
									configMap: name: "\(#config.metadata.name)-mysql-initdb"
								},
							]
						}
					},
				]
			}
		}
		if #config.mysql.primary.persistence.enabled {
			volumeClaimTemplates: [
				{
					metadata: {
						name: "data"
						labels: {
							"app.kubernetes.io/name":     "mysql"
							"app.kubernetes.io/instance": #config.metadata.name
						}
					}
					spec: {
						accessModes: ["ReadWriteOnce"]
						resources: requests: storage: #config.mysql.primary.persistence.size
					}
				},
			]
		}
	}
}
