package templates

import (
	"list"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config: #Config
	#cmName?: string

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "wordpress"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		if !#config.autoscaling.enabled {
			replicas: #config.replicaCount
		}
		strategy: type: "Recreate"
		selector: matchLabels: #config.#wordpressSelectorLabels
		template: {
			metadata: {
				if len(#config.podAnnotations) > 0 {
					annotations: #config.podAnnotations
				}
				labels: {
					for k, v in #config.#wordpressSelectorLabels {
						(k): v
					}
					for k, v in #config.podLabels {
						(k): v
					}
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds

				initContainers: list.Concat([
					[
						{
							name:            "wait-for-db"
							image:           #config.waitForDb.image.reference
							imagePullPolicy: #config.waitForDb.image.pullPolicy
							securityContext: {
								allowPrivilegeEscalation: false
								capabilities: drop: ["ALL"]
							}
							command: [
								"sh",
								"-c",
								"""
									echo "Waiting for database at ${DB_HOST}:${DB_PORT}..."
									until nc -z -w2 "${DB_HOST}" "${DB_PORT}"; do
									  echo "Database not ready, retrying in 2s..."
									  sleep 2
									done
									echo "Database is ready."
									""",
							]
							env: [
								{
									name:  "DB_HOST"
									value: #config.#databaseHost
								},
								{
									name:  "DB_PORT"
									value: #config.#databasePort
								},
							]
						},
					],
					if #config.#coreSyncEnabled {
						[
							{
								name:            "sync-wordpress-core"
								image:           #config.image.reference
								imagePullPolicy: #config.image.pullPolicy
								command: [
									"sh",
									"-ec",
									"""
										read_version() {
										  awk -F"'" '/^\\$wp_version = / { print $2; exit }' "$1"
										}
										source_version="$(read_version /usr/src/wordpress/wp-includes/version.php)"
										if [ -z "$source_version" ]; then
										  echo "Unable to read the WordPress version from the image." >&2
										  exit 1
										fi
										if [ ! -f /var/www/html/wp-includes/version.php ]; then
										  if [ ! -f /var/www/html/index.php ]; then
										    echo "WordPress core is not initialized; the main container will seed version ${source_version}."
										    exit 0
										  fi
										  echo "Persisted core is incomplete; synchronizing version ${source_version}."
										  target_version=""
										else
										  target_version="$(read_version /var/www/html/wp-includes/version.php)"
										fi
										completion_marker=/var/www/html/.helmforge-core-version
										completed_version="$(cat "$completion_marker" 2>/dev/null || true)"
										if [ "$source_version" = "$target_version" ] && [ "$source_version" = "$completed_version" ]; then
										  echo "WordPress core ${target_version} is already synchronized."
										  exit 0
										fi
										if [ -n "$target_version" ] && [ "$source_version" != "$target_version" ]; then
										  newest_version="$(printf '%s\\n%s\\n' "$source_version" "$target_version" | sort -V | tail -n 1)"
										  if [ "$newest_version" = "$target_version" ]; then
										    echo "Persisted WordPress core ${target_version} is newer than image core ${source_version}; skipping downgrade."
										    exit 0
										  fi
										fi
										echo "Synchronizing WordPress core ${target_version} -> ${source_version}."
										stage=/var/www/html/.helmforge-core-sync
										rm -rf "$stage"
										mkdir -p "$stage"
										cp -a /usr/src/wordpress/wp-admin /usr/src/wordpress/wp-includes "$stage/"
										for source_file in /usr/src/wordpress/*; do
										  [ -f "$source_file" ] || continue
										  [ "$(basename "$source_file")" = "wp-config.php" ] && continue
										  cp -a "$source_file" "$stage/"
										done
										staged_version="$(read_version "$stage/wp-includes/version.php")"
										if [ "$staged_version" != "$source_version" ]; then
										  echo "Staged WordPress core failed version validation." >&2
										  exit 1
										fi
										rm -rf /var/www/html/wp-admin.previous /var/www/html/wp-includes.previous
										[ ! -d /var/www/html/wp-admin ] || mv /var/www/html/wp-admin /var/www/html/wp-admin.previous
										mv "$stage/wp-admin" /var/www/html/wp-admin
										[ ! -d /var/www/html/wp-includes ] || mv /var/www/html/wp-includes /var/www/html/wp-includes.previous
										mv "$stage/wp-includes" /var/www/html/wp-includes
										for staged_file in "$stage"/*; do
										  [ -f "$staged_file" ] || continue
										  cp -f "$staged_file" /var/www/html/
										done
										printf '%s\\n' "$source_version" > "${completion_marker}.tmp"
										mv "${completion_marker}.tmp" "$completion_marker"
										rm -rf "$stage" /var/www/html/wp-admin.previous /var/www/html/wp-includes.previous
										chown -R 33:33 /var/www/html/wp-admin /var/www/html/wp-includes
										for source_file in /usr/src/wordpress/*; do
										  [ -f "$source_file" ] || continue
										  [ "$(basename "$source_file")" = "wp-config.php" ] && continue
										  chown 33:33 "/var/www/html/$(basename "$source_file")"
										done
										""",
								]
								securityContext: {
									allowPrivilegeEscalation: false
									runAsNonRoot:             false
									runAsUser:                0
									capabilities: {
										add: [
											"CHOWN",
											"DAC_OVERRIDE",
											"FOWNER",
										]
										drop: ["ALL"]
									}
								}
								volumeMounts: [
									{
										name:      "wordpress-data"
										mountPath: "/var/www/html"
									},
								]
							},
						]
					},
					if #config.#apachePortConfigEnabled {
						[
							{
								name:            "configure-apache-port"
								image:           #config.image.reference
								imagePullPolicy: #config.image.pullPolicy
								command: [
									"sh",
									"-ec",
									"""
										cp -a /etc/apache2/. /work/apache2/
										sed -ri 's|^Listen 80$|Listen \(#config.containerPorts.http)|' /work/apache2/ports.conf
										sed -ri 's!<VirtualHost \\*:80>!<VirtualHost *:\(#config.containerPorts.http)>!' /work/apache2/sites-available/000-default.conf
										grep -Fqx 'Listen \(#config.containerPorts.http)' /work/apache2/ports.conf
										grep -Fq '<VirtualHost *:\(#config.containerPorts.http)>' /work/apache2/sites-available/000-default.conf
										""",
								]
								securityContext: {
									allowPrivilegeEscalation: false
									runAsNonRoot:             false
									runAsUser:                0
									capabilities: drop: ["ALL"]
								}
								volumeMounts: [
									{
										name:      "apache-config"
										mountPath: "/work/apache2"
									},
								]
							},
						]
					},
					#config.extraInitContainers,
				])

				containers: list.Concat([
					[
						{
							name:            "wordpress"
							image:           #config.image.reference
							imagePullPolicy: #config.image.pullPolicy
							securityContext: #config.securityContext
							env: list.Concat([
								[
									{
										name:  "WORDPRESS_DB_HOST"
										value: "\(#config.#databaseHost):\(#config.#databasePort)"
									},
									{
										name:  "WORDPRESS_DB_NAME"
										value: #config.#databaseName
									},
									{
										name:  "WORDPRESS_DB_USER"
										value: #config.#databaseUsername
									},
									{
										name: "WORDPRESS_DB_PASSWORD"
										valueFrom: secretKeyRef: {
											name: #config.#databaseSecretName
											key:  #config.#databaseSecretKey
										}
									},
									{
										name:  "WORDPRESS_TABLE_PREFIX"
										value: #config.wordpress.tablePrefix
									},
								],
								if #config.wordpress.debug {
									[
										{
											name:  "WORDPRESS_DEBUG"
											value: "1"
										},
									]
								},
								if #config.#redisPasswordEnabled {
									[
										{
											name: "WP_REDIS_PASSWORD"
											valueFrom: secretKeyRef: {
												name: #config.#redisSecretName
												key:  #config.#redisSecretKey
											}
										},
									]
								},
								if #config.#generatedConfigExtra != "" {
									[
										{
											name:  "WORDPRESS_CONFIG_EXTRA"
											value: #config.#generatedConfigExtra
										},
									]
								},
								[
									{
										name:  "WORDPRESS_HTTP_PORT"
										value: "\(#config.containerPorts.http)"
									},
								],
								#config.wordpress.extraEnv,
							])
							if len(#config.wordpress.extraEnvFrom) > 0 {
								envFrom: #config.wordpress.extraEnvFrom
							}
							ports: [
								{
									name:          "http"
									containerPort: #config.containerPorts.http
									protocol:      "TCP"
								},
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
							volumeMounts: list.Concat([
								[
									{
										name:      "wordpress-data"
										mountPath: "/var/www/html"
									},
								],
								if #config.php.ini != "" {
									[
										{
											name:      "php-config"
											mountPath: "/usr/local/etc/php/conf.d/custom.ini"
											subPath:   "custom.ini"
											readOnly:  true
										},
									]
								},
								if #config.#apachePortConfigEnabled {
									[
										{
											name:      "apache-config"
											mountPath: "/etc/apache2"
											readOnly:  true
										},
									]
								},
								#config.extraVolumeMounts,
							])
						},
					],
					if #config.metrics.enabled {
						[
							{
								name:            "metrics"
								image:           #config.metrics.image.reference
								imagePullPolicy: #config.metrics.image.pullPolicy
								securityContext: {
									allowPrivilegeEscalation: false
									capabilities: drop: ["ALL"]
								}
								args: [
									"--scrape_uri=http://localhost:\(#config.containerPorts.http)/server-status?auto",
								]
								ports: [
									{
										name:          "metrics"
										containerPort: #config.metrics.port
										protocol:      "TCP"
									},
								]
							},
						]
					},
					#config.extraContainers,
				])

				volumes: list.Concat([
					[
						{
							name: "wordpress-data"
							if #config.persistence.enabled {
								persistentVolumeClaim: claimName: #config.#pvcClaimName
							}
							if !#config.persistence.enabled {
								emptyDir: {}
							}
						},
					],
					if #config.php.ini != "" {
						[
							{
								name: "php-config"
								configMap: {
									name: #cmName
									items: [
										{
											key:  "custom.ini"
											path: "custom.ini"
										},
									]
								}
							},
						]
					},
					if #config.#apachePortConfigEnabled {
						[
							{
								name:     "apache-config"
								emptyDir: {}
							},
						]
					},
					#config.extraVolumes,
				])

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
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
			}
		}
	}
}
