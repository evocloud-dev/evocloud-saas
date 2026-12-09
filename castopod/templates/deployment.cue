package templates

import (
	"list"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata:   #config.metadata
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.replicas
		strategy: {
			type: appsv1.#RollingUpdateDeploymentStrategyType
		}
		selector: matchLabels: {
			#config.selector.labels
			"app.kubernetes.io/component": "castopod"
		}
		template: {
			metadata: {
				labels: {
					#config.selector.labels
					"app.kubernetes.io/component": "castopod"
					if #config.podLabels != _|_ {
						#config.podLabels
					}
				}
				if #config.podAnnotations != _|_ {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				if #config.imagePullSecrets != _|_ {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:           #config._serviceAccountName
				automountServiceAccountToken: #config.automountServiceAccountToken
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
				securityContext:               #config.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds

				initContainers: [
					{
						name:            "setup"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: [
							"sh",
							"-c",
							#"""
								set -eu
								deadline=$(( $(date +%s) + DATABASE_WAIT_TIMEOUT ))
								until php -r 'try { new PDO("mysql:host=".getenv("CP_DATABASE_HOSTNAME").";port=".getenv("CP_DATABASE_PORT").";dbname=".getenv("CP_DATABASE_NAME"), getenv("CP_DATABASE_USERNAME"), getenv("CP_DATABASE_PASSWORD")); } catch (Throwable $e) { exit(1); }'; do
								  if [ "$(date +%s)" -ge "$deadline" ]; then
								    echo "Database ${CP_DATABASE_HOSTNAME}:${CP_DATABASE_PORT} not reachable after ${DATABASE_WAIT_TIMEOUT}s" >&2
								    exit 1
								  fi
								  echo "Waiting for database ${CP_DATABASE_HOSTNAME}:${CP_DATABASE_PORT}..."
								  sleep 3
								done
								mkdir -p /mnt/data/public-media
								cp -an /var/www/html/public/media/. /mnt/data/public-media/
								# The upstream bootstrap writes .env, runs migrations, and clears the cache.
								# It does not write the database port, so a patched copy adds it to .env.
								# Its log prints the whole .env, so only non-secret lines are shown.
								sed '/^database.default.DBPrefix=/a database.default.port=${CP_DATABASE_PORT}' /etc/s6-overlay/s6-rc.d/bootstrap/prepare-environment.sh > /tmp/prepare-environment.sh
								if ! grep -q '^database.default.port=' /tmp/prepare-environment.sh; then
								  echo "Unable to add the database port to the upstream bootstrap script" >&2
								  exit 1
								fi
								if ! sh /tmp/prepare-environment.sh > /tmp/prepare.log 2>&1; then
								  grep -vE '^[A-Za-z0-9_.]+=' /tmp/prepare.log >&2 || true
								  exit 1
								fi
								grep -vE '^[A-Za-z0-9_.]+=' /tmp/prepare.log || true
								cp /var/www/html/.env /mnt/env/.env
								if [ "${CASTOPOD_ADMIN_CREATE}" = "true" ]; then
								  if out=$(printf '%s\n%s\n' "$CASTOPOD_ADMIN_PASSWORD" "$CASTOPOD_ADMIN_PASSWORD" | php spark install:create-superadmin -n "$CASTOPOD_ADMIN_USERNAME" -e "$CASTOPOD_ADMIN_EMAIL" 2>&1); then
								    echo "Superadmin ${CASTOPOD_ADMIN_USERNAME} created"
								  elif printf '%s' "$out" | grep -q "already created"; then
								    echo "Superadmin already exists; skipped"
								  else
								    printf '%s\n' "$out" | grep -vF "$CASTOPOD_ADMIN_PASSWORD" >&2
								    exit 1
								  fi
								fi
								"""#,
						]
						env: #config._setupEnv
						if #config.setup.resources != _|_ {
							resources: #config.setup.resources
						}
						securityContext: #config.securityContext
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/mnt/data"
							},
							{
								name:      "env"
								mountPath: "/mnt/env"
							},
						]
					},
				]

				containers: [
					{
						name:            "castopod"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: [
							"frankenphp",
							"run",
							"--config",
							"/etc/frankenphp/Caddyfile",
							"--adapter",
							"caddyfile",
						]
						ports: [
							{
								name:          "http"
								containerPort: #config.castopod.port
								protocol:      "TCP"
							},
						]
						env: #config._runtimeEnv
						if #config.probes.startup.enabled {
							startupProbe: {
								httpGet: {
									path: #config.probes.path
									port: "http"
								}
								initialDelaySeconds: #config.probes.startup.initialDelaySeconds
								periodSeconds:       #config.probes.startup.periodSeconds
								timeoutSeconds:      #config.probes.startup.timeoutSeconds
								failureThreshold:    #config.probes.startup.failureThreshold
							}
						}
						if #config.probes.liveness.enabled {
							livenessProbe: {
								httpGet: {
									path: #config.probes.path
									port: "http"
								}
								initialDelaySeconds: #config.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.probes.liveness.periodSeconds
								timeoutSeconds:      #config.probes.liveness.timeoutSeconds
								failureThreshold:    #config.probes.liveness.failureThreshold
							}
						}
						if #config.probes.readiness.enabled {
							readinessProbe: {
								httpGet: {
									path: #config.probes.path
									port: "http"
								}
								initialDelaySeconds: #config.probes.readiness.initialDelaySeconds
								periodSeconds:       #config.probes.readiness.periodSeconds
								timeoutSeconds:      #config.probes.readiness.timeoutSeconds
								failureThreshold:    #config.probes.readiness.failureThreshold
							}
						}
						if #config.resources != _|_ {
							resources: #config.resources
						}
						securityContext: #config.securityContext
						volumeMounts:    list.Concat([#config._dataMounts, #config.extraVolumeMounts])
					},
					if #config.scheduler.enabled {
						{
							name:            "scheduler"
							image:           #config.image.reference
							imagePullPolicy: #config.image.pullPolicy
							command: [
								"supercronic",
								"/etc/s6-overlay/s6-rc.d/supercronic/crontab",
							]
							env: #config._runtimeEnv
							if #config.scheduler.resources != _|_ {
								resources: #config.scheduler.resources
							}
							securityContext: #config.securityContext
							volumeMounts:    #config._dataMounts
						}
					},
				]

				volumes: list.Concat([
					[
						{
							name: "data"
							if #config.persistence.enabled {
								persistentVolumeClaim: claimName: #config._pvcName
							}
							if !#config.persistence.enabled {
								emptyDir: {}
							}
						},
						{
							name: "env"
							emptyDir: {
								medium:    "Memory"
								sizeLimit: "1Mi"
							}
						},
					],
					#config.extraVolumes,
				])

				if #config.nodeSelector != _|_ {
					nodeSelector: #config.nodeSelector
				}
				if #config.affinity != _|_ {
					affinity: #config.affinity
				}
				if #config.tolerations != _|_ {
					tolerations: #config.tolerations
				}
				if #config.topologySpreadConstraints != _|_ {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
			}
		}
	}
}
