// SPDX-License-Identifier: Apache-2.0

package templates

import (
	appsv1 "k8s.io/api/apps/v1"
)

#Deployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		replicas: #config.replicaCount
		strategy: #config.strategy
		selector: matchLabels: #config.selector.labels
		template: {
			metadata: {
				labels: #config.selector.labels
				if len(#config.podAnnotations) > 0 {
					annotations: #config.podAnnotations
				}
			}
			spec: {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:            #config.#serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
				if #config.schedulerName != "" {
					schedulerName: #config.schedulerName
				}
				if #config.dnsConfig != _|_ {
					dnsConfig: #config.dnsConfig
				}
				if len(#config.hostAliases) > 0 {
					hostAliases: #config.hostAliases
				}

				if (#config.persistence.enabled && #config.volumePermissions.enabled) || #config.#databaseMode != "sqlite" || len(#config.gitea.ldap) > 0 || len(#config.gitea.oauth) > 0 {
					initContainers: [
						if #config.persistence.enabled && #config.volumePermissions.enabled {
							{
								name:            "volume-permissions"
								image:           #config.volumePermissions.image.reference
								imagePullPolicy: #config.volumePermissions.image.pullPolicy
								command: [
									"sh",
									"-ec",
									"""
										mkdir -p /var/lib/gitea /etc/gitea
										chown -R 1000:1000 /var/lib/gitea /etc/gitea
										""",
								]
								securityContext: #config.volumePermissions.securityContext
								volumeMounts: [
									{
										name:      "data"
										mountPath: "/var/lib/gitea"
										subPath:   "data"
									},
									{
										name:      "data"
										mountPath: "/etc/gitea"
										subPath:   "config"
									},
								]
							}
						},
						if #config.#databaseMode != "sqlite" {
							{
								name:            "wait-for-db"
								image:           #config.waitImage.reference
								imagePullPolicy: #config.waitImage.pullPolicy
								securityContext: #config.securityContext
								command: [
									"sh",
									"-c",
									"""
										echo "Waiting for \(#config.#databaseHost):\(#config.#databasePort) ..."
										until nc -z -w2 \(#config.#databaseHost) \(#config.#databasePort); do
										  sleep 2
										done
										echo "Database is reachable."
										""",
								]
							}
						},
						if len(#config.gitea.ldap) > 0 || len(#config.gitea.oauth) > 0 {
							{
								name:            "configure-gitea"
								image:           #config.image.reference
								imagePullPolicy: #config.image.pullPolicy
								securityContext: #config.securityContext
								command:         ["/bin/bash", "/usr/sbinx/configure_gitea.sh"]
								env: [
									{
										name:  "GITEA_APP_INI"
										value: "/etc/gitea/app.ini"
									},
									{
										name:  "GITEA__server__APP_DATA_PATH"
										value: "/var/lib/gitea/data"
									},
									{
										name:  "GITEA__database__DB_TYPE"
										value: #config.#dbType
									},
									if #config.#databaseMode != "sqlite" {
										{
											name:  "GITEA__database__HOST"
											value: #config.#dbHostPort
										}
									},
									if #config.#databaseMode != "sqlite" {
										{
											name:  "GITEA__database__NAME"
											value: #config.#databaseName
										}
									},
									if #config.#databaseMode != "sqlite" {
										{
											name:  "GITEA__database__USER"
											value: #config.#databaseUsername
										}
									},
									if #config.#databaseMode != "sqlite" {
										{
											name: "GITEA__database__PASSWD"
											valueFrom: secretKeyRef: {
												name: #config.#databaseSecretName
												key:  #config.#databaseSecretKey
											}
										}
									},
									for idx, v in #config.gitea.ldap if v.existingSecret != "" {
										{
											name: "GITEA_LDAP_BIND_DN_\(idx)"
											valueFrom: secretKeyRef: {
												name: v.existingSecret
												key:  "bindDn"
											}
										}
									},
									for idx, v in #config.gitea.ldap if v.existingSecret != "" {
										{
											name: "GITEA_LDAP_PASSWORD_\(idx)"
											valueFrom: secretKeyRef: {
												name: v.existingSecret
												key:  "bindPassword"
											}
										}
									},
									for idx, v in #config.gitea.ldap if v.existingSecret == "" {
										{
											name:  "GITEA_LDAP_BIND_DN_\(idx)"
											value: v.bindDn
										}
									},
									for idx, v in #config.gitea.ldap if v.existingSecret == "" {
										{
											name:  "GITEA_LDAP_PASSWORD_\(idx)"
											value: v.bindPassword
										}
									},
									for idx, v in #config.gitea.oauth if v.existingSecret != "" {
										{
											name: "GITEA_OAUTH_KEY_\(idx)"
											valueFrom: secretKeyRef: {
												name: v.existingSecret
												key:  "key"
											}
										}
									},
									for idx, v in #config.gitea.oauth if v.existingSecret != "" {
										{
											name: "GITEA_OAUTH_SECRET_\(idx)"
											valueFrom: secretKeyRef: {
												name: v.existingSecret
												key:  "secret"
											}
										}
									},
								]
								volumeMounts: [
									if #config.persistence.enabled {
										{
											name:      "data"
											mountPath: "/var/lib/gitea"
											subPath:   "data"
										}
									},
									if #config.persistence.enabled {
										{
											name:      "data"
											mountPath: "/etc/gitea"
											subPath:   "config"
										}
									},
									{
										name:      "init-scripts"
										mountPath: "/usr/sbinx"
										readOnly:  true
									},
								]
							}
						},
					]
				}

				containers: [
					{
						name:            "gitea"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: [
							"sh",
							"-ec",
							"""
								mkdir -p "$(dirname "${GITEA_APP_INI}")"
								if [ ! -f "${GITEA_APP_INI}" ]; then
								  touch "${GITEA_APP_INI}"
								fi
								exec /usr/bin/dumb-init -- /usr/local/bin/docker-entrypoint.sh
								""",
						]
						ports: [
							{
								name:          "http"
								containerPort: #config.containerPorts.http
								protocol:      "TCP"
							},
							if #config.service.ssh.enabled {
								{
									name:          "ssh"
									containerPort: #config.gitea.sshPort
									protocol:      "TCP"
									if #config.service.ssh.hostPort != _|_ {
										hostPort: #config.service.ssh.hostPort
									}
								}
							},
						]
						if len(#config.gitea.envFrom) > 0 {
							envFrom: #config.gitea.envFrom
						}
						env: [
							{
								name:  "GITEA_APP_INI"
								value: "/etc/gitea/app.ini"
							},
							{
								name:  "GITEA__server__APP_DATA_PATH"
								value: "/var/lib/gitea/data"
							},
							{
								name:  "GITEA__server__HTTP_PORT"
								value: "\(#config.containerPorts.http)"
							},
							{
								name:  "GITEA__server__DOMAIN"
								value: #config.#domain
							},
							if #config.gitea.rootUrl != "" {
								{
									name:  "GITEA__server__ROOT_URL"
									value: #config.gitea.rootUrl
								}
							},
							{
								name:  "GITEA__server__SSH_DOMAIN"
								value: #config.#domain
							},
							{
								name:  "GITEA__server__SSH_PORT"
								value: "\(#config.gitea.sshPort)"
							},
							{
								name:  "GITEA__server__SSH_LISTEN_PORT"
								value: "\(#config.gitea.sshPort)"
							},
							{
								name:  "GITEA__server__START_SSH_SERVER"
								value: "true"
							},
							{
								name:  "GITEA__server__LFS_START_SERVER"
								value: "\(#config.gitea.lfsEnabled)"
							},
							{
								name:  "GITEA__server__RUN_MODE"
								value: #config.gitea.runMode
							},
							{
								name:  "GITEA__APP_NAME"
								value: #config.gitea.appName
							},
							if #config.gitea.disableRegistration {
								{
									name:  "GITEA__service__DISABLE_REGISTRATION"
									value: "true"
								}
							},
							if #config.gitea.requireSignIn {
								{
									name:  "GITEA__service__REQUIRE_SIGNIN_VIEW"
									value: "true"
								}
							},
							{
								name:  "GITEA__database__DB_TYPE"
								value: #config.#dbType
							},
							if #config.#databaseMode != "sqlite" {
								{
									name:  "GITEA__database__HOST"
									value: #config.#dbHostPort
								}
							},
							if #config.#databaseMode != "sqlite" {
								{
									name:  "GITEA__database__NAME"
									value: #config.#databaseName
								}
							},
							if #config.#databaseMode != "sqlite" {
								{
									name:  "GITEA__database__USER"
									value: #config.#databaseUsername
								}
							},
							if #config.#databaseMode != "sqlite" {
								{
									name: "GITEA__database__PASSWD"
									valueFrom: secretKeyRef: {
										name: #config.#databaseSecretName
										key:  #config.#databaseSecretKey
									}
								}
							},
							if #config.valkey.enabled {
								{
									name:  "GITEA__queue__TYPE"
									value: "redis"
								}
							},
							if #config.valkey.enabled {
								{
									name:  "GITEA__queue__CONN_STR"
									value: #config.#valkeyConnStr
								}
							},
							if #config.valkey.enabled {
								{
									name:  "GITEA__session__PROVIDER"
									value: "redis"
								}
							},
							if #config.valkey.enabled {
								{
									name:  "GITEA__session__PROVIDER_CONFIG"
									value: #config.#valkeyConnStr
								}
							},
							if #config.valkey.enabled {
								{
									name:  "GITEA__cache__ADAPTER"
									value: "redis"
								}
							},
							if #config.valkey.enabled {
								{
									name:  "GITEA__cache__HOST"
									value: #config.#valkeyConnStr
								}
							},
							if #config.gitea.metrics.enabled {
								{
									name:  "GITEA__metrics__ENABLED"
									value: "true"
								}
							},
							if #config.gitea.metrics.enabled && #config.gitea.metrics.token != "" {
								{
									name:  "GITEA__metrics__TOKEN"
									value: #config.gitea.metrics.token
								}
							},
							for section, keys in #config.gitea.config for k, v in keys {
								{
									name:  "GITEA__\(section)__\(k)"
									value: "\(v)"
								}
							},
							for e in #config.gitea.extraEnv {e},
						]
						if #config.startupProbe.enabled {
							startupProbe: {
								httpGet: {
									path: #config.startupProbe.path
									port: "http"
								}
								initialDelaySeconds: #config.startupProbe.initialDelaySeconds
								periodSeconds:       #config.startupProbe.periodSeconds
								timeoutSeconds:      #config.startupProbe.timeoutSeconds
								failureThreshold:    #config.startupProbe.failureThreshold
							}
						}
						if #config.livenessProbe.enabled {
							livenessProbe: {
								httpGet: {
									path: #config.livenessProbe.path
									port: "http"
								}
								initialDelaySeconds: #config.livenessProbe.initialDelaySeconds
								periodSeconds:       #config.livenessProbe.periodSeconds
								timeoutSeconds:      #config.livenessProbe.timeoutSeconds
								failureThreshold:    #config.livenessProbe.failureThreshold
							}
						}
						if #config.readinessProbe.enabled {
							readinessProbe: {
								httpGet: {
									path: #config.readinessProbe.path
									port: "http"
								}
								initialDelaySeconds: #config.readinessProbe.initialDelaySeconds
								periodSeconds:       #config.readinessProbe.periodSeconds
								timeoutSeconds:      #config.readinessProbe.timeoutSeconds
								failureThreshold:    #config.readinessProbe.failureThreshold
							}
						}
						if #config.resources != _|_ {
							resources: #config.resources
						}
						securityContext: #config.securityContext
						if #config.persistence.enabled || #config.gitea.gpg.enabled || len(#config.extraVolumeMounts) > 0 {
							volumeMounts: [
								if #config.persistence.enabled {
									{
										name:      "data"
										mountPath: "/var/lib/gitea"
										subPath:   "data"
									}
								},
								if #config.persistence.enabled {
									{
										name:      "data"
										mountPath: "/etc/gitea"
										subPath:   "config"
									}
								},
								if #config.gitea.gpg.enabled {
									{
										name:      "gpg-key"
										mountPath: "/tmp/gpg"
										readOnly:  true
									}
								},
								for vm in #config.extraVolumeMounts {vm},
							]
						}
					},
					for c in #config.extraContainers {c},
				]

				if #config.persistence.enabled || #config.gitea.gpg.enabled || len(#config.gitea.ldap) > 0 || len(#config.gitea.oauth) > 0 || len(#config.extraVolumes) > 0 {
					volumes: [
						if #config.persistence.enabled {
							{
								name: "data"
								persistentVolumeClaim: claimName: #config.#pvcName
							}
						},
						if #config.gitea.gpg.enabled {
							{
								name: "gpg-key"
								secret: secretName: #config.#gpgSecretName
							}
						},
						if len(#config.gitea.ldap) > 0 || len(#config.gitea.oauth) > 0 {
							{
								name: "init-scripts"
								secret: {
									secretName:  "\(#config.#fullname)-init"
									defaultMode: 0o755
								}
							}
						},
						for v in #config.extraVolumes {v},
					]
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
				if len(#config.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
			}
		}
	}
}
