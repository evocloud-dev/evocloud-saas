package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#SchedulerDeployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata:   #config.components.scheduler
	spec: appsv1.#DeploymentSpec & {
		// Strictly single replica to prevent duplicate scheduled tasks
		replicas: 1
		selector: matchLabels: #config.components.scheduler.#LabelSelector
		template: {
			metadata: {
				labels: #config.components.scheduler.#LabelSelector
				if #config.podAnnotations != _|_ {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext:              #config.podSecurityContext
				initContainers: [
					{
						name:            "wait-for-db"
						image:           #config.postgresql.image.reference
						imagePullPolicy: #config.postgresql.image.pullPolicy
						command: ["sh", "-c", """
							until pg_isready -h $DB_HOST -p $DB_PORT -U $DB_USERNAME; do
								echo 'Waiting for database...';
								sleep 2;
							done;
						"""]
						envFrom: [
							{configMapRef: name: #config.components.env.name},
							{secretRef: name: #config.#secretName},
						]
					},
					{
						name:            "wait-for-redis"
						image:           #config.redis.image.reference
						imagePullPolicy: #config.redis.image.pullPolicy
						command: ["sh", "-c", """
							until [ "$(REDISCLI_AUTH="${REDIS_PASSWORD:-}" redis-cli -h "$REDIS_HOST" -p "$REDIS_PORT" ping 2>/dev/null)" = "PONG" ]; do
								echo 'Waiting for redis...';
								sleep 2;
							done;
						"""]
						envFrom: [
							{configMapRef: name: #config.components.env.name},
							{secretRef: name: #config.#secretName},
						]
					},
				]
				containers: [
					{
						name:            "scheduler"
						image:           #config.scheduler.image.reference
						imagePullPolicy: #config.scheduler.image.pullPolicy
						command: ["php", "artisan", "schedule:work"]
						if len(#config.opnform.extraEnv) > 0 {
							env: #config.opnform.extraEnv
						}
						envFrom: [
							{configMapRef: name: #config.components.env.name},
							{secretRef: name: #config.#secretName},
							for src in #config.opnform.extraEnvFrom {src},
						]
						if #config.#useLocalStoragePVC {
							volumeMounts: [
								{
									name:      "opnform-storage"
									mountPath: "/usr/share/nginx/html/storage"
								},
							]
						}
						resources:       #config.scheduler.resources
						securityContext: #config.securityContext
						if #config.scheduler.probes.startup.enabled {
							startupProbe: {
								exec: {
									command: ["php", "/usr/share/nginx/html/artisan", "app:scheduler-status", "--mode=check", "--max-minutes=3"]
								}
								initialDelaySeconds: #config.scheduler.probes.startup.initialDelaySeconds
								periodSeconds:       #config.scheduler.probes.startup.periodSeconds
								timeoutSeconds:      #config.scheduler.probes.startup.timeoutSeconds
								failureThreshold:    #config.scheduler.probes.startup.failureThreshold
							}
						}
						if #config.scheduler.probes.liveness.enabled {
							livenessProbe: {
								exec: {
									command: ["php", "/usr/share/nginx/html/artisan", "app:scheduler-status", "--mode=check", "--max-minutes=3"]
								}
								initialDelaySeconds: #config.scheduler.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.scheduler.probes.liveness.periodSeconds
								timeoutSeconds:      #config.scheduler.probes.liveness.timeoutSeconds
								failureThreshold:    #config.scheduler.probes.liveness.failureThreshold
							}
						}
					},
				]
				if #config.#useLocalStoragePVC {
					volumes: [
						{
							name: "opnform-storage"
							persistentVolumeClaim: claimName: #config.components.storage.name
						},
					]
				}
				nodeSelector: #config.nodeSelector
				tolerations:  #config.tolerations
				affinity:     #config.affinity
				if #config.imagePullSecrets != _|_ {
					imagePullSecrets: #config.imagePullSecrets
				}
			}
		}
	}
}
