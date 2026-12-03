package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#WorkerDeployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata:   #config.components.worker
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.worker.replicaCount
		selector: matchLabels: #config.components.worker.#LabelSelector
		template: {
			metadata: {
				labels: #config.components.worker.#LabelSelector
				if #config.podAnnotations != _|_ {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:            #config.#serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				terminationGracePeriodSeconds: #config.worker.terminationGracePeriodSeconds
				securityContext:               #config.podSecurityContext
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
						name:            "worker"
						image:           #config.worker.image.reference
						imagePullPolicy: #config.worker.image.pullPolicy
						command: ["php", "artisan", "queue:work"]
						if len(#config.opnform.extraEnv) > 0 {
							env: #config.opnform.extraEnv
						}
						envFrom: [
							{configMapRef: name: #config.components.env.name},
							{secretRef: name: #config.#secretName},
							for s in #config.opnform.extraEnvFrom {s},
						]
						if #config.#useLocalStoragePVC {
							volumeMounts: [
								{
									name:      "opnform-storage"
									mountPath: "/usr/share/nginx/html/storage"
								},
							]
						}
						resources:       #config.worker.resources
						securityContext: #config.securityContext
						if #config.worker.probes.startup.enabled {
							startupProbe: {
								exec: {
									command: ["pgrep", "-f", "php artisan queue:work"]
								}
								initialDelaySeconds: #config.worker.probes.startup.initialDelaySeconds
								periodSeconds:       #config.worker.probes.startup.periodSeconds
								timeoutSeconds:      #config.worker.probes.startup.timeoutSeconds
								failureThreshold:    #config.worker.probes.startup.failureThreshold
							}
						}
						if #config.worker.probes.liveness.enabled {
							livenessProbe: {
								exec: {
									command: ["pgrep", "-f", "php artisan queue:work"]
								}
								initialDelaySeconds: #config.worker.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.worker.probes.liveness.periodSeconds
								timeoutSeconds:      #config.worker.probes.liveness.timeoutSeconds
								failureThreshold:    #config.worker.probes.liveness.failureThreshold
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
