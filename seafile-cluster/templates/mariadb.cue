package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#MariaDBService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		selector: {
			app: "\(#config.metadata.name)-mariadb"
		}
		ports: [{
			name:       "mysql"
			port:       3306
			targetPort: 3306
			protocol:   "TCP"
		}]
	}
}

#MariaDBStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      "\(#config.metadata.name)-mariadb"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "mariadb"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.metadata.name)-mariadb"
		replicas:    1
		selector: matchLabels: {
			app: "\(#config.metadata.name)-mariadb"
		}
		template: {
			metadata: {
				labels: {
					app: "\(#config.metadata.name)-mariadb"
					if #config.podLabels != _|_ {
						for k, v in #config.podLabels {
							"\(k)": v
						}
					}
				}
			}
			spec: corev1.#PodSpec & {
				enableServiceLinks: false
				if #config.mariadb.serviceAccountName != "" {
					serviceAccountName: #config.mariadb.serviceAccountName
				}
				if #config.mariadb.serviceAccountName == "" && #config.serviceAccountName != _|_ {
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
					name:            "mariadb"
					image:           #config.mariadb.image
					imagePullPolicy: "IfNotPresent"
					ports: [{
						name:          "mysql"
						containerPort: 3306
						protocol:      "TCP"
					}]
					env: [
						{
							name: "MARIADB_ROOT_PASSWORD"
							valueFrom: secretKeyRef: {
								name: #config.#secretName
								key:  "INIT_SEAFILE_MYSQL_ROOT_PASSWORD"
							}
						},
						{
							name:  "MARIADB_AUTO_UPGRADE"
							value: "1"
						},
					]
					securityContext: {
						allowPrivilegeEscalation: false
						runAsNonRoot:             true
						runAsUser:                999
						runAsGroup:               999
						capabilities: drop: ["ALL"]
					}
					livenessProbe: {
						exec: command: ["sh", "-c", "mariadb-admin ping -h 127.0.0.1 -u root -p\"$MARIADB_ROOT_PASSWORD\""]
						initialDelaySeconds: 30
						periodSeconds:       10
						timeoutSeconds:      5
						failureThreshold:    6
					}
					readinessProbe: {
						exec: command: ["sh", "-c", "mariadb-admin ping -h 127.0.0.1 -u root -p\"$MARIADB_ROOT_PASSWORD\""]
						initialDelaySeconds: 10
						periodSeconds:       5
						timeoutSeconds:      3
						failureThreshold:    6
					}
					resources: #config.mariadb.resources
					volumeMounts: [{
						name:      "data"
						mountPath: "/var/lib/mysql"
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
				if #config.mariadb.persistence.storageClassName != "" {
					storageClassName: #config.mariadb.persistence.storageClassName
				}
				resources: requests: storage: #config.mariadb.persistence.size
			}
		}]
	}
}
