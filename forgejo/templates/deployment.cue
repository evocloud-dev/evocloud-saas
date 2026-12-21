package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config:         #Config
	#configChecksum: string

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			#config.deployment.labels
		}
		if len(#config.deployment.annotations) > 0 {
			annotations: #config.deployment.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.replicaCount
		strategy: {
			type: #config.strategy.type
			if #config.strategy.type == "RollingUpdate" {
				rollingUpdate: {
					maxUnavailable: #config.strategy.rollingUpdate.maxUnavailable
					maxSurge:       #config.strategy.rollingUpdate.maxSurge
				}
			}
		}
		selector: matchLabels: {
			#config.selector.labels
			#config.deployment.labels
		}
		template: {
			metadata: {
				annotations: {
					"checksum/config": #configChecksum
					#config.gitea.podAnnotations
				}
				labels: {
					#config.metadata.labels
					#config.deployment.labels
				}
			}
			spec: corev1.#PodSpec & {
				if #config.schedulerName != "" {
					schedulerName: #config.schedulerName
				}
				if #config.serviceAccount.create || #config.serviceAccount.name != "" {
					if #config.serviceAccount.name != "" {
						serviceAccountName: #config.serviceAccount.name
					}
					if #config.serviceAccount.name == "" {
						serviceAccountName: #config.metadata.name
					}
				}
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				securityContext: #config.podSecurityContext

				initContainers: [
					{
						name:            "init-directories"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["/usr/sbin/init_directory_structure.sh"]
						env: [
							{name: "GITEA_APP_INI", value: "/data/gitea/conf/app.ini"},
							{name: "GITEA_CUSTOM", value: "/data/gitea"},
							{name: "GITEA_WORK_DIR", value: "/data"},
							{name: "GITEA_TEMP", value: "/tmp/gitea"},
							for e in #config.deployment.env {e},
							if #config.signing.enabled && (#config.signing.privateKey != "" || #config.signing.existingSecret != "") {
								{name: "GNUPGHOME", value: #config.signing.gpgHome}
							},
						]
						volumeMounts: [
							{name: "init", mountPath: "/usr/sbin"},
							{name: "temp", mountPath: "/tmp"},
							{
								name:      "data"
								mountPath: "/data"
								if #config.persistence.subPath != "" {
									subPath: #config.persistence.subPath
								}
							},
							for m in #config.extraInitVolumeMounts {m},
						]
						securityContext: #config.containerSecurityContext
						resources:       #config.initContainers.resources
					},
					{
						name:            "init-app-ini"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["/usr/sbin/config_environment.sh"]
						env: [
							{name: "GITEA_APP_INI", value: "/data/gitea/conf/app.ini"},
							{name: "GITEA_CUSTOM", value: "/data/gitea"},
							{name: "GITEA_WORK_DIR", value: "/data"},
							{name: "GITEA_TEMP", value: "/tmp/gitea"},
							if #config.cnpg.main.enabled {
								{
									name: "FORGEJO__DATABASE__PASSWD"
									valueFrom: secretKeyRef: {
										name: "\(#config.metadata.name)-cnpg-main-user"
										key:  "password"
									}
								}
							},
							if #config.postgresql.enabled {
								{
									name: "FORGEJO__DATABASE__PASSWD"
									valueFrom: secretKeyRef: {
										if #config.postgresql.auth.existingSecret != "" {
											name: #config.postgresql.auth.existingSecret
										}
										if #config.postgresql.auth.existingSecret == "" {
											name: "\(#config.metadata.name)-postgresql"
										}
										key: #config.postgresql.auth.existingSecretPasswordKey
									}
								}
							},
							for e in #config.deployment.env {e},
							for e in #config.gitea.additionalConfigFromEnvs {e},
						]
						volumeMounts: [
							{name: "config", mountPath: "/usr/sbin"},
							{name: "temp", mountPath: "/tmp"},
							{
								name:      "data"
								mountPath: "/data"
								if #config.persistence.subPath != "" {
									subPath: #config.persistence.subPath
								}
							},
							{name: "inline-config-sources", mountPath: "/env-to-ini-mounts/inlines/"},
							for idx, _ in #config.gitea.additionalConfigSources {
								{
									name:      "additional-config-sources-\(idx)"
									mountPath: "/env-to-ini-mounts/additionals/\(idx)/"
								}
							},
							for m in #config.extraInitVolumeMounts {m},
						]
						securityContext: #config.containerSecurityContext
						resources:       #config.initContainers.resources
					},
					if #config.signing.enabled && (#config.signing.privateKey != "" || #config.signing.existingSecret != "") {
						{
							name:            "configure-gpg"
							image:           #config.image.reference
							imagePullPolicy: #config.image.pullPolicy
							command: ["/usr/sbin/configure_gpg_environment.sh"]
							securityContext: {
								#config.containerSecurityContext
								if #config.containerSecurityContext.runAsUser == _|_ {
									runAsUser: 1000
								}
							}
							env: [
								{name: "GNUPGHOME", value: #config.signing.gpgHome},
							]
							volumeMounts: [
								{name: "init", mountPath: "/usr/sbin"},
								{
								name:      "data"
								mountPath: "/data"
								if #config.persistence.subPath != "" {
									subPath: #config.persistence.subPath
								}
							},
								{name: "gpg-private-key", mountPath: "/raw", readOnly: true},
								for m in #config.extraVolumeMounts {m},
							]
							resources: #config.initContainers.resources
						}
					},
					if #config.signing.enabled && (#config.signing.ssh.privateKey != "" || #config.signing.ssh.existingSecret != "") {
						{
							name:            "configure-ssh-signing"
							image:           #config.image.reference
							imagePullPolicy: #config.image.pullPolicy
							command: ["/usr/sbin/configure_ssh_signing.sh"]
							securityContext: {
								#config.containerSecurityContext
								if #config.containerSecurityContext.runAsUser == _|_ {
									runAsUser: 1000
								}
							}
							volumeMounts: [
								{name: "init", mountPath: "/usr/sbin"},
								{
								name:      "data"
								mountPath: "/data"
								if #config.persistence.subPath != "" {
									subPath: #config.persistence.subPath
								}
							},
								{name: "ssh-signing-key", mountPath: "/raw", readOnly: true},
								for m in #config.extraVolumeMounts {m},
							]
							resources: #config.initContainers.resources
						}
					},
					{
						name:            "configure-gitea"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["/usr/sbin/configure_gitea.sh"]
						securityContext: {
								#config.containerSecurityContext
								if #config.containerSecurityContext.runAsUser == _|_ {
									runAsUser: 1000
								}
							}
						env: [
							{name: "GITEA_APP_INI", value: "/data/gitea/conf/app.ini"},
							{name: "GITEA_CUSTOM", value: "/data/gitea"},
							{name: "GITEA_WORK_DIR", value: "/data"},
							{name: "GITEA_TEMP", value: "/tmp/gitea"},
							if #config.image.rootless {
								{name: "HOME", value: "/data/gitea/git"}
							},
							for idx, val in #config.gitea.ldap {
								if val.existingSecret != "" {
									{
										name: "GITEA_LDAP_BIND_DN_\(idx)"
										valueFrom: secretKeyRef: {
											key:  "bindDn"
											name: val.existingSecret
										}
									}
								}
								if val.existingSecret == "" {
									{
										name: "GITEA_LDAP_BIND_DN_\(idx)"
										if val.bindDn != _|_ {
											value: "\(val.bindDn)"
										}
										if val.bindDn == _|_ {
											value: ""
										}
									}
								}
							},
							for idx, val in #config.gitea.ldap {
								if val.existingSecret != "" {
									{
										name: "GITEA_LDAP_PASSWORD_\(idx)"
										valueFrom: secretKeyRef: {
											key:  "bindPassword"
											name: val.existingSecret
										}
									}
								}
								if val.existingSecret == "" {
									{
										name: "GITEA_LDAP_PASSWORD_\(idx)"
										if val.bindPassword != _|_ {
											value: "\(val.bindPassword)"
										}
										if val.bindPassword == _|_ {
											value: ""
										}
									}
								}
							},
							for idx, val in #config.gitea.oauth if val.existingSecret != "" {
								{
									name: "GITEA_OAUTH_KEY_\(idx)"
									valueFrom: secretKeyRef: {
										key:  "key"
										name: val.existingSecret
									}
								}
							},
							for idx, val in #config.gitea.oauth if val.existingSecret != "" {
								{
									name: "GITEA_OAUTH_SECRET_\(idx)"
									valueFrom: secretKeyRef: {
										key:  "secret"
										name: val.existingSecret
									}
								}
							},
							if #config.gitea.admin.existingSecret != "" || #config.gitea.admin.username != "" {
								{
									name: "GITEA_ADMIN_USERNAME"
									valueFrom: secretKeyRef: {
										key: "username"
										if #config.gitea.admin.existingSecret != "" {
											name: #config.gitea.admin.existingSecret
										}
										if #config.gitea.admin.existingSecret == "" {
											name: "\(#config.metadata.name)-admin"
										}
									}
								}
							},
							if #config.gitea.admin.existingSecret != "" || #config.gitea.admin.username != "" {
								{
									name: "GITEA_ADMIN_PASSWORD"
									valueFrom: secretKeyRef: {
										key: "password"
										if #config.gitea.admin.existingSecret != "" {
											name: #config.gitea.admin.existingSecret
										}
										if #config.gitea.admin.existingSecret == "" {
											name: "\(#config.metadata.name)-admin"
										}
									}
								}
							},
							if #config.gitea.admin.existingSecret != "" || #config.gitea.admin.username != "" {
								{
									name:  "GITEA_ADMIN_PASSWORD_MODE"
									value: #config.gitea.admin.passwordMode
								}
							},
							for e in #config.deployment.env {e},
						]
						volumeMounts: [
							{name: "init", mountPath: "/usr/sbin"},
							{name: "temp", mountPath: "/tmp"},
							{
								name:      "data"
								mountPath: "/data"
								if #config.persistence.subPath != "" {
									subPath: #config.persistence.subPath
								}
							},
							for m in #config.extraInitVolumeMounts {m},
						]
						resources: #config.initContainers.resources
					},
				]

				terminationGracePeriodSeconds: #config.deployment.terminationGracePeriodSeconds

				containers: [
					{
						name:            "forgejo"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						env: [
							{name: "SSH_LISTEN_PORT", value: "\(#config.gitea.config.server.SSH_LISTEN_PORT)"},
							{name: "SSH_PORT", value: "\(#config.gitea.config.server.SSH_PORT)"},
							if !#config.image.rootless {
								{name: "SSH_LOG_LEVEL", value: #config.gitea.ssh.logLevel}
							},
							{name: "GITEA_APP_INI", value: "/data/gitea/conf/app.ini"},
							{name: "GITEA_CUSTOM", value: "/data/gitea"},
							{name: "GITEA_WORK_DIR", value: "/data"},
							{name: "GITEA_TEMP", value: "/tmp/gitea"},
							{name: "TMPDIR", value: "/tmp/gitea"},
							if #config.image.rootless {
								{name: "HOME", value: "/data/gitea/git"}
							},
							if #config.signing.enabled && (#config.signing.privateKey != "" || #config.signing.existingSecret != "") {
								{name: "GNUPGHOME", value: #config.signing.gpgHome}
							},
							for e in #config.deployment.env {e},
						]
						ports: [
							{
								name:          "ssh"
								containerPort: #config.gitea.config.server.SSH_LISTEN_PORT
								if #config.service.ssh.hostPort != 0 {
									hostPort: #config.service.ssh.hostPort
								}
							},
							{
								name:          "http"
								containerPort: #config.gitea.config.server.HTTP_PORT
							},
							if #config.gitea.config.server.ENABLE_PPROF {
								{
									name:          "profiler"
									containerPort: 6060
								}
							},
						]
						if #config.gitea.livenessProbe.enabled {
							livenessProbe: {
								if #config.gitea.livenessProbe.tcpSocket != _|_ {
									tcpSocket: #config.gitea.livenessProbe.tcpSocket
								}
								if #config.gitea.livenessProbe.httpGet != _|_ {
									httpGet: #config.gitea.livenessProbe.httpGet
								}
								if #config.gitea.livenessProbe.exec != _|_ {
									exec: #config.gitea.livenessProbe.exec
								}
								initialDelaySeconds: #config.gitea.livenessProbe.initialDelaySeconds
								timeoutSeconds:      #config.gitea.livenessProbe.timeoutSeconds
								periodSeconds:       #config.gitea.livenessProbe.periodSeconds
								successThreshold:    #config.gitea.livenessProbe.successThreshold
								failureThreshold:    #config.gitea.livenessProbe.failureThreshold
							}
						}
						if #config.gitea.readinessProbe.enabled {
							readinessProbe: {
								if #config.gitea.readinessProbe.httpGet != _|_ {
									httpGet: #config.gitea.readinessProbe.httpGet
								}
								if #config.gitea.readinessProbe.tcpSocket != _|_ {
									tcpSocket: #config.gitea.readinessProbe.tcpSocket
								}
								if #config.gitea.readinessProbe.exec != _|_ {
									exec: #config.gitea.readinessProbe.exec
								}
								initialDelaySeconds: #config.gitea.readinessProbe.initialDelaySeconds
								timeoutSeconds:      #config.gitea.readinessProbe.timeoutSeconds
								periodSeconds:       #config.gitea.readinessProbe.periodSeconds
								successThreshold:    #config.gitea.readinessProbe.successThreshold
								failureThreshold:    #config.gitea.readinessProbe.failureThreshold
							}
						}
						if #config.gitea.startupProbe.enabled {
							startupProbe: {
								if #config.gitea.startupProbe.tcpSocket != _|_ {
									tcpSocket: #config.gitea.startupProbe.tcpSocket
								}
								if #config.gitea.startupProbe.httpGet != _|_ {
									httpGet: #config.gitea.startupProbe.httpGet
								}
								if #config.gitea.startupProbe.exec != _|_ {
									exec: #config.gitea.startupProbe.exec
								}
								initialDelaySeconds: #config.gitea.startupProbe.initialDelaySeconds
								timeoutSeconds:      #config.gitea.startupProbe.timeoutSeconds
								periodSeconds:       #config.gitea.startupProbe.periodSeconds
								successThreshold:    #config.gitea.startupProbe.successThreshold
								failureThreshold:    #config.gitea.startupProbe.failureThreshold
							}
						}
						resources:       #config.resources
						securityContext: {
							if len(#config.containerSecurityContext) > 0 {
								#config.containerSecurityContext
							}
							if len(#config.containerSecurityContext) == 0 {
								#config.securityContext
							}
						}
						volumeMounts: [
							{name: "temp", mountPath: "/tmp"},
							{
								name:      "data"
								mountPath: "/data"
								if #config.persistence.subPath != "" {
									subPath: #config.persistence.subPath
								}
							},
							for m in #config.extraContainerVolumeMounts {m},
						]
					},
					for c in #config.extraContainers {c},
				]

				if len(#config.global.hostAliases) > 0 {
					hostAliases: #config.global.hostAliases
				}
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if #config.affinity != _|_ {
					affinity: #config.affinity
				}
				if len(#config.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if #config.dnsPolicy != "" {
					dnsPolicy: #config.dnsPolicy
				}
				if #config.dnsConfig != _|_ {
					dnsConfig: #config.dnsConfig
				}

				volumes: [
					{
						name: "init"
						secret: {
							secretName:  "\(#config.metadata.name)-init"
							defaultMode: 110
						}
					},
					{
						name: "config"
						secret: {
							secretName:  #config.metadata.name
							defaultMode: 110
						}
					},
					for v in #config.extraVolumes {v},
					{
						name: "inline-config-sources"
						secret: {
							secretName: "\(#config.metadata.name)-inline-config"
						}
					},
					for idx, src in #config.gitea.additionalConfigSources {
						{
							name: "additional-config-sources-\(idx)"
							src
						}
					},
					{
						name: "temp"
						emptyDir: {}
					},
					if #config.signing.enabled && (#config.signing.privateKey != "" || #config.signing.existingSecret != "") {
						{
							name: "gpg-private-key"
							secret: {
								if #config.signing.existingSecret != "" {
									secretName: #config.signing.existingSecret
								}
								if #config.signing.existingSecret == "" {
									secretName: "\(#config.metadata.name)-gpg-key"
								}
								items: [{
									key:  "privateKey"
									path: "private.asc"
								}]
								defaultMode: 64
							}
						}
					},
					if #config.signing.enabled && (#config.signing.ssh.privateKey != "" || #config.signing.ssh.existingSecret != "") {
						{
							name: "ssh-signing-key"
							secret: {
								if #config.signing.ssh.existingSecret != "" {
									secretName: #config.signing.ssh.existingSecret
								}
								if #config.signing.ssh.existingSecret == "" {
									secretName: "\(#config.metadata.name)-ssh-signing-key"
								}
								items: [{
									key:  "privateKey"
									path: "ssh-signing-key"
								}]
								defaultMode: 64
							}
						}
					},
					if #config.persistence.enabled && #config.persistence.mount {
						{
							name: "data"
							persistentVolumeClaim: {
								claimName: #config.persistence.claimName
							}
						}
					},
					if !#config.persistence.enabled {
						{
							name: "data"
							emptyDir: {}
						}
					},
				]
			}
		}
	}
}
