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
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext:              #config.podSecurityContext

				if (#config.persistence.enabled && #config.volumePermissions.enabled) || #config.#databaseMode != "sqlite" {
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
								}
							},
						]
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
						if #config.persistence.enabled {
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
				]

				if #config.persistence.enabled {
					volumes: [
						{
							name: "data"
							persistentVolumeClaim: claimName: #config.#pvcName
						},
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
			}
		}
	}
}
