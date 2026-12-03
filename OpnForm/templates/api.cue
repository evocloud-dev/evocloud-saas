package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#APIDeployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata:   #config.components.api
	spec: appsv1.#DeploymentSpec & {
		if !#config.api.autoscaling.enabled {
			replicas: #config.api.replicaCount
		}
		selector: matchLabels: #config.components.api.#LabelSelector
		template: {
			metadata: {
				labels: #config.components.api.#LabelSelector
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
						name:            "php-fpm"
						image:           #config.api.image.reference
						imagePullPolicy: #config.api.image.pullPolicy
						ports: [
							{
								name:          "fastcgi"
								containerPort: 9000
								protocol:      "TCP"
							},
						]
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
						resources:       #config.api.resources
						securityContext: #config.securityContext
						if #config.api.probes.startup.enabled {
							startupProbe: {
								exec: {
									command: ["php", "/usr/share/nginx/html/artisan", "about"]
								}
								initialDelaySeconds: #config.api.probes.startup.initialDelaySeconds
								periodSeconds:       #config.api.probes.startup.periodSeconds
								timeoutSeconds:      #config.api.probes.startup.timeoutSeconds
								failureThreshold:    #config.api.probes.startup.failureThreshold
							}
						}
						if #config.api.probes.liveness.enabled {
							livenessProbe: {
								exec: {
									command: ["php", "/usr/share/nginx/html/artisan", "about"]
								}
								initialDelaySeconds: #config.api.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.api.probes.liveness.periodSeconds
								timeoutSeconds:      #config.api.probes.liveness.timeoutSeconds
								failureThreshold:    #config.api.probes.liveness.failureThreshold
							}
						}
						if #config.api.probes.readiness.enabled {
							readinessProbe: {
								exec: {
									command: ["php", "/usr/share/nginx/html/artisan", "about"]
								}
								initialDelaySeconds: #config.api.probes.readiness.initialDelaySeconds
								periodSeconds:       #config.api.probes.readiness.periodSeconds
								timeoutSeconds:      #config.api.probes.readiness.timeoutSeconds
								failureThreshold:    #config.api.probes.readiness.failureThreshold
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

#APIService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata:   #config.components.api
	spec: corev1.#ServiceSpec & {
		type:     corev1.#ServiceTypeClusterIP
		selector: #config.components.api.#LabelSelector
		ports: [
			{
				port:       9000
				targetPort: 9000
				protocol:   "TCP"
				name:       "fastcgi"
			},
		]
	}
}
