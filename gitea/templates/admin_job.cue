// SPDX-License-Identifier: Apache-2.0

package templates

import (
	batchv1 "k8s.io/api/batch/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#AdminJob: batchv1.#Job & {
	#config: #Config

	apiVersion: "batch/v1"
	kind:       "Job"
	metadata: {
		name:      "\(#config.#fullname)-admin-create"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		annotations: {
			for k, v in #config.#commonAnnotations if timoniv1.Action.Oneoff[k] == _|_ {
				(k): v
			}
			for k, v in timoniv1.Action.Oneoff {
				(k): v
			}
		}
	}
	spec: {
		backoffLimit: 3
		template: {
			metadata: labels: #config.selector.labels & {
				"app.kubernetes.io/component": "admin-create"
			}
			spec: {
				restartPolicy:                "Never"
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				initContainers: [
					{
						name:            "wait-for-gitea"
						image:           #config.waitImage.reference
						imagePullPolicy: #config.waitImage.pullPolicy
						command: [
							"sh",
							"-c",
							"""
								echo "Waiting for Gitea to be ready..."
								until wget -q -O /dev/null http://\(#config.#fullname)-http:\(#config.service.http.port)/api/healthz; do
								  sleep 3
								done
								echo "Gitea is ready."
								""",
						]
					},
				]
				containers: [
					{
						name:            "admin-create"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: [
							"sh",
							"-c",
							"""
								gitea admin user create \\
								  --config "${GITEA_APP_INI}" \\
								  --username "${ADMIN_USERNAME}" \\
								  --password "${ADMIN_PASSWORD}" \\
								  --email "${ADMIN_EMAIL}" \\
								  --admin \\
								  --must-change-password=false || true
								""",
						]
						env: [
							{
								name: "ADMIN_USERNAME"
								valueFrom: secretKeyRef: {
									name: #config.#adminSecretName
									key:  "admin-username"
								}
							},
							{
								name: "ADMIN_PASSWORD"
								valueFrom: secretKeyRef: {
									name: #config.#adminSecretName
									key:  "admin-password"
								}
							},
							{
								name: "ADMIN_EMAIL"
								valueFrom: secretKeyRef: {
									name: #config.#adminSecretName
									key:  "admin-email"
								}
							},
							{
								name:  "GITEA_WORK_DIR"
								value: "/var/lib/gitea"
							},
							{
								name:  "GITEA_APP_INI"
								value: "/etc/gitea/app.ini"
							},
						]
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
			}
		}
	}
}
