package templates

import (
	corev1 "k8s.io/api/core/v1"
	batchv1 "k8s.io/api/batch/v1"
)

#MigrationJob: batchv1.#Job & {
	#config:    #Config
	apiVersion: "batch/v1"
	kind:       "Job"
	metadata:   #config.components.migrate
	spec: batchv1.#JobSpec & {
		backoffLimit: 5
		template: corev1.#PodTemplateSpec & {
			metadata: labels: #config.components.migrate.#LabelSelector
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				restartPolicy:                "OnFailure"
				initContainers: [
					{
						name:            "wait-for-db"
						image:           #config.postgresql.image.reference
						imagePullPolicy: #config.postgresql.image.pullPolicy
						command: ["sh", "-c", """
							until pg_isready -h $DB_HOST -p $DB_PORT -U $DB_USERNAME; do
								echo 'Waiting for database to be ready...';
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
						name:            "migrate"
						image:           #config.api.image.reference
						imagePullPolicy: #config.api.image.pullPolicy
						command: ["php", "artisan", "migrate", "--force", "--isolated=75", "--no-interaction"]
						if len(#config.opnform.extraEnv) > 0 {
							env: #config.opnform.extraEnv
						}
						envFrom: [
							{configMapRef: name: #config.components.env.name},
							{secretRef: name: #config.#secretName},
							for src in #config.opnform.extraEnvFrom {src},
						]
					},
				]
			}
		}
	}
}
