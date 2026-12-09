// SPDX-License-Identifier: Apache-2.0

package templates

import (
	"list"

	batchv1 "k8s.io/api/batch/v1"
	corev1 "k8s.io/api/core/v1"
)

#BackupCronJob: batchv1.#CronJob & {
	#config: #Config

	apiVersion: "batch/v1"
	kind:       "CronJob"
	metadata: {
		name:      "\(#config.#fullname)-backup"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "backup"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: batchv1.#CronJobSpec & {
		schedule:                   #config.backup.schedule
		suspend:                    #config.backup.suspend
		concurrencyPolicy:          #config.backup.concurrencyPolicy
		successfulJobsHistoryLimit: #config.backup.successfulJobsHistoryLimit
		failedJobsHistoryLimit:     #config.backup.failedJobsHistoryLimit
		jobTemplate: spec: {
			backoffLimit: #config.backup.backoffLimit
			template: {
				metadata: {
					labels: {
						for k, v in #config.#selectorLabels {
							(k): v
						}
						"app.kubernetes.io/component": "backup"
					}
					if len(#config.backup.podAnnotations) > 0 {
						annotations: #config.backup.podAnnotations
					}
				}
				spec: corev1.#PodSpec & {
					restartPolicy:                "Never"
					serviceAccountName:           #config.#backupServiceAccountName
					automountServiceAccountToken: #config.backup.serviceAccount.automountServiceAccountToken
					initContainers: [
						{
							name:  "dump-database"
							image: #config.backup.images.worker
							securityContext: {
								allowPrivilegeEscalation: false
								capabilities: drop: ["ALL"]
							}
							command: ["/bin/sh", "/scripts/dump-database.sh"]
							env: [
								{
									name:  "MYSQL_HOST"
									value: #config.#backupDatabaseHost
								},
								{
									name:  "MYSQL_PORT"
									value: #config.#backupDatabasePort
								},
								{
									name:  "MYSQL_DATABASE"
									value: #config.#backupDatabaseName
								},
								{
									name:  "MYSQL_USER"
									value: #config.#backupDatabaseUsername
								},
								{
									name: "MYSQL_PASSWORD"
									valueFrom: secretKeyRef: {
										name: #config.#backupDatabasePasswordSecretName
										key:  #config.#backupDatabasePasswordSecretKey
									}
								},
								{
									name:  "MYSQL_DUMP_EXTRA_ARGS"
									value: #config.backup.database.mysqldumpArgs
								},
							]
							volumeMounts: [
								{
									name:      "backup-out"
									mountPath: "/backup/out"
								},
								{
									name:      "backup-scripts"
									mountPath: "/scripts"
									readOnly:  true
								},
							]
							if #config.backup.resources != _|_ {
								resources: #config.backup.resources
							}
						},
						{
							name:  "archive-content"
							image: #config.backup.images.archiver
							securityContext: {
								allowPrivilegeEscalation: false
								capabilities: drop: ["ALL"]
							}
							command: ["/bin/sh", "/scripts/archive-content.sh"]
							volumeMounts: [
								{
									name:      "backup-out"
									mountPath: "/backup/out"
								},
								{
									name:      "backup-scripts"
									mountPath: "/scripts"
									readOnly:  true
								},
								{
									name:      "wordpress-data"
									mountPath: "/var/www/html"
									readOnly:  true
								},
							]
							if #config.backup.resources != _|_ {
								resources: #config.backup.resources
							}
						},
					]
					containers: [
						{
							name:  "upload"
							image: #config.backup.images.uploader
							securityContext: {
								allowPrivilegeEscalation: false
								capabilities: drop: ["ALL"]
							}
							command: ["/bin/sh", "/scripts/upload-backup.sh"]
							env: list.Concat([
								[
									{
										name:  "S3_ENDPOINT"
										value: #config.backup.s3.endpoint
									},
									{
										name:  "S3_BUCKET"
										value: #config.backup.s3.bucket
									},
									{
										name:  "S3_PREFIX"
										value: #config.backup.s3.prefix
									},
									{
										name:  "S3_CREATE_BUCKET_IF_NOT_EXISTS"
										value: "\(#config.backup.s3.createBucketIfNotExists)"
									},
								],
								if !#config.backup.s3.credentialsFromPodIdentity {
									[
										{
											name: "S3_ACCESS_KEY"
											valueFrom: secretKeyRef: {
												name: #config.#backupSecretName
												key:  #config.backup.s3.existingSecretAccessKeyKey
											}
										},
										{
											name: "S3_SECRET_KEY"
											valueFrom: secretKeyRef: {
												name: #config.#backupSecretName
												key:  #config.backup.s3.existingSecretSecretKeyKey
											}
										},
									]
								},
								if #config.backup.s3.region != "" {
									[
										{
											name:  "AWS_REGION"
											value: #config.backup.s3.region
										},
									]
								},
							])
							volumeMounts: [
								{
									name:      "backup-out"
									mountPath: "/backup/out"
								},
								{
									name:      "backup-scripts"
									mountPath: "/scripts"
									readOnly:  true
								},
							]
							if #config.backup.resources != _|_ {
								resources: #config.backup.resources
							}
						},
					]
					volumes: [
						{
							name:     "backup-out"
							emptyDir: {}
						},
						{
							name: "backup-scripts"
							configMap: {
								name:        "\(#config.#fullname)-backup"
								defaultMode: 493 // 0755
							}
						},
						{
							name: "wordpress-data"
							if #config.persistence.enabled {
								persistentVolumeClaim: claimName: #config.#pvcClaimName
							}
							if !#config.persistence.enabled {
								emptyDir: {}
							}
						},
					]
				}
			}
		}
	}
}
