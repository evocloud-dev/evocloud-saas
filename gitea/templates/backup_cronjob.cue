// SPDX-License-Identifier: Apache-2.0

package templates

import (
	batchv1 "k8s.io/api/batch/v1"
)

#BackupCronJob: batchv1.#CronJob & {
	#config: #Config

	apiVersion: "batch/v1"
	kind:       "CronJob"
	metadata: {
		name:      "\(#config.#fullname)-backup"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		schedule:                   #config.backup.schedule
		suspend:                    #config.backup.suspend
		concurrencyPolicy:          #config.backup.concurrencyPolicy
		successfulJobsHistoryLimit: #config.backup.successfulJobsHistoryLimit
		failedJobsHistoryLimit:     #config.backup.failedJobsHistoryLimit
		jobTemplate: spec: {
			backoffLimit: #config.backup.backoffLimit
			template: {
				metadata: labels: #config.selector.labels & {
					"app.kubernetes.io/component": "backup"
				}
				spec: {
					restartPolicy:                "Never"
					serviceAccountName:           #config.#backupServiceAccountName
					automountServiceAccountToken: #config.backup.serviceAccount.automountServiceAccountToken
					if len(#config.imagePullSecrets) > 0 {
						imagePullSecrets: #config.imagePullSecrets
					}
					initContainers: [
						if #config.#databaseMode == "sqlite" {
							{
								name:    "sqlite-backup"
								image:   #config.backup.images.sqlite
								command: ["/bin/sh", "/scripts/sqlite-backup.sh"]
								securityContext: {
									allowPrivilegeEscalation: false
									capabilities: drop: ["ALL"]
									readOnlyRootFilesystem: true
									runAsNonRoot:           true
								}
								env: [
									{
										name:  "BACKUP_ARCHIVE_PREFIX"
										value: #config.backup.archivePrefix
									},
								]
								if #config.backup.resources != _|_ {
									resources: #config.backup.resources
								}
								volumeMounts: [
									{
										name:      "scripts"
										mountPath: "/scripts"
									},
									{
										name:      "backup-workdir"
										mountPath: "/backup/out"
									},
									{
										name:      "data"
										mountPath: "/var/lib/gitea"
										readOnly:  true
									},
								]
							}
						},
						if #config.#databaseMode != "sqlite" && #config.#databaseVendor == "postgres" {
							{
								name:    "postgres-backup"
								image:   #config.backup.images.postgresql
								command: ["/bin/sh", "/scripts/postgres-backup.sh"]
								securityContext: {
									allowPrivilegeEscalation: false
									capabilities: drop: ["ALL"]
									readOnlyRootFilesystem: true
									runAsNonRoot:           true
								}
								env: [
									{
										name:  "BACKUP_ARCHIVE_PREFIX"
										value: #config.backup.archivePrefix
									},
									{
										name:  "PG_DUMP_EXTRA_ARGS"
										value: #config.backup.database.postgresDumpArgs
									},
									{
										name:  "DB_HOST"
										value: #config.#backupDatabaseHost
									},
									{
										name:  "DB_PORT"
										value: #config.#backupDatabasePort
									},
									{
										name:  "DB_NAME"
										value: #config.#backupDatabaseName
									},
									{
										name:  "DB_USERNAME"
										value: #config.#backupDatabaseUsername
									},
									{
										name: "DB_PASSWORD"
										valueFrom: secretKeyRef: {
											name: #config.#backupDatabasePasswordSecretName
											key:  #config.#backupDatabasePasswordSecretKey
										}
									},
								]
								if #config.backup.resources != _|_ {
									resources: #config.backup.resources
								}
								volumeMounts: [
									{
										name:      "scripts"
										mountPath: "/scripts"
									},
									{
										name:      "backup-workdir"
										mountPath: "/backup/out"
									},
								]
							}
						},
						if #config.#databaseMode != "sqlite" && #config.#databaseVendor == "mysql" {
							{
								name:    "mysql-backup"
								image:   #config.backup.images.mysql
								command: ["/bin/sh", "/scripts/mysql-backup.sh"]
								securityContext: {
									allowPrivilegeEscalation: false
									capabilities: drop: ["ALL"]
									readOnlyRootFilesystem: true
									runAsNonRoot:           true
								}
								env: [
									{
										name:  "BACKUP_ARCHIVE_PREFIX"
										value: #config.backup.archivePrefix
									},
									{
										name:  "MYSQL_DUMP_EXTRA_ARGS"
										value: #config.backup.database.mysqlDumpArgs
									},
									{
										name:  "DB_HOST"
										value: #config.#backupDatabaseHost
									},
									{
										name:  "DB_PORT"
										value: #config.#backupDatabasePort
									},
									{
										name:  "DB_NAME"
										value: #config.#backupDatabaseName
									},
									{
										name:  "DB_USERNAME"
										value: #config.#backupDatabaseUsername
									},
									{
										name: "DB_PASSWORD"
										valueFrom: secretKeyRef: {
											name: #config.#backupDatabasePasswordSecretName
											key:  #config.#backupDatabasePasswordSecretKey
										}
									},
								]
								if #config.backup.resources != _|_ {
									resources: #config.backup.resources
								}
								volumeMounts: [
									{
										name:      "scripts"
										mountPath: "/scripts"
									},
									{
										name:      "backup-workdir"
										mountPath: "/backup/out"
									},
								]
							}
						},
					]
					containers: [
						{
							name:    "upload"
							image:   #config.backup.images.uploader
							command: ["/bin/sh", "/scripts/upload-backup.sh"]
							securityContext: {
								allowPrivilegeEscalation: false
								capabilities: drop: ["ALL"]
								readOnlyRootFilesystem: true
								runAsNonRoot:           true
							}
							env: [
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
							if #config.backup.resources != _|_ {
								resources: #config.backup.resources
							}
							volumeMounts: [
								{
									name:      "scripts"
									mountPath: "/scripts"
								},
								{
									name:      "backup-workdir"
									mountPath: "/backup/out"
								},
							]
						},
					]
					volumes: [
						{
							name: "scripts"
							configMap: name: "\(#config.#fullname)-backup-scripts"
						},
						{
							name: "backup-workdir"
							emptyDir: sizeLimit: #config.backup.scratchSizeLimit
						},
						if #config.#databaseMode == "sqlite" {
							{
								name: "data"
								persistentVolumeClaim: claimName: #config.#pvcName
							}
						},
					]
				}
			}
		}
	}
}
