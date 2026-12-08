package templates

import (
	batchv1 "k8s.io/api/batch/v1"
	corev1 "k8s.io/api/core/v1"
)

#BackupServiceAccount: corev1.#ServiceAccount & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      #config._backupServiceAccountName
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "backup"
		}
		if len(#config._baseAnnotations) > 0 || len(#config.backup.serviceAccount.annotations) > 0 {
			annotations: {
				for k, v in #config._baseAnnotations if #config.backup.serviceAccount.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.backup.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	automountServiceAccountToken: #config.backup.serviceAccount.automountServiceAccountToken
}

#BackupConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config._fullname)-backup-scripts"
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	data: {
		"mariadb-backup.sh": """
			#!/bin/sh
			set -eu
			timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
			archive="/backup/out/${BACKUP_ARCHIVE_PREFIX}-mariadb-${timestamp}.sql.gz"
			mkdir -p /backup/out
			export MYSQL_PWD="${DB_PASSWORD}"
			mysqldump \\
			  --host="${DB_HOST}" \\
			  --port="${DB_PORT}" \\
			  --user="${DB_USERNAME}" \\
			  "${DB_NAME}" \\
			  "$@" | gzip -c > "${archive}"
			printf "%s" "${archive}" > /backup/out/backup-file
			"""
		"upload-backup.sh": """
			#!/bin/sh
			set -eu
			archive="$(cat /backup/out/backup-file)"
			target="backup/${S3_BUCKET}"
			if [ -n "${S3_PREFIX:-}" ]; then
			  target="${target}/${S3_PREFIX}"
			fi
			if [ "${S3_CREDENTIALS_FROM_POD_IDENTITY}" = "true" ]; then
			  export MC_HOST_backup="${S3_ENDPOINT}"
			  sts_domain="amazonaws.com"
			  case "${AWS_REGION}" in
			    cn-*) sts_domain="amazonaws.com.cn" ;;
			  esac
			  export MC_STS_ENDPOINT_backup="https://sts.${AWS_REGION}.${sts_domain}"
			else
			  mc --config-dir "${MC_CONFIG_DIR}" alias set backup "${S3_ENDPOINT}" "${S3_ACCESS_KEY}" "${S3_SECRET_KEY}"
			fi
			if [ "${S3_CREATE_BUCKET_IF_NOT_EXISTS}" = "true" ]; then
			  if [ "${S3_CREDENTIALS_FROM_POD_IDENTITY}" = "true" ]; then
			    mc --config-dir "${MC_CONFIG_DIR}" mb --ignore-existing --region="${AWS_REGION}" "backup/${S3_BUCKET}"
			  else
			    mc --config-dir "${MC_CONFIG_DIR}" mb --ignore-existing "backup/${S3_BUCKET}"
			  fi
			fi
			mc --config-dir "${MC_CONFIG_DIR}" cp "${archive}" "${target}/"
			"""
	}
}

#BackupCronJob: batchv1.#CronJob & {
	#config: #Config

	apiVersion: "batch/v1"
	kind:       "CronJob"
	metadata: {
		name:      "\(#config._fullname)-backup"
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: batchv1.#CronJobSpec & {
		schedule:                   #config.backup.schedule
		suspend:                    #config.backup.suspend
		concurrencyPolicy:          #config.backup.concurrencyPolicy
		successfulJobsHistoryLimit: #config.backup.successfulJobsHistoryLimit
		failedJobsHistoryLimit:     #config.backup.failedJobsHistoryLimit
		jobTemplate: {
			spec: {
				backoffLimit: #config.backup.backoffLimit
				template: {
					metadata: {
						labels: #config._selectorLabels & {
							"app.kubernetes.io/component": "backup"
						}
					}
					spec: corev1.#PodSpec & {
						restartPolicy:                 corev1.#RestartPolicyNever
						serviceAccountName:            #config._backupServiceAccountName
						automountServiceAccountToken:  #config.backup.serviceAccount.automountServiceAccountToken
						securityContext:               #config.backup.podSecurityContext
						terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
						if len(#config.imagePullSecrets) > 0 {
							imagePullSecrets: #config.imagePullSecrets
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
						initContainers: [
							{
								name:            "mariadb-backup"
								image:           #config.backup.images.mariadb
								imagePullPolicy: corev1.#PullIfNotPresent
								command: ["/bin/sh", "/scripts/mariadb-backup.sh"]
								if len(#config.backup.database.mysqldumpArgs) > 0 {
									args: #config.backup.database.mysqldumpArgs
								}
								securityContext: #config.backup.securityContext
								env: [
									{name: "BACKUP_ARCHIVE_PREFIX", value: #config.backup.archivePrefix},
									{name: "DB_HOST", value: #config._databaseHost},
									{name: "DB_PORT", value: #config._databasePort},
									{name: "DB_USERNAME", value: #config._databaseRootUser},
									{name: "DB_NAME", value: #config._databaseName},
									{
										name: "DB_PASSWORD"
										valueFrom: secretKeyRef: {
											name: #config._databaseSecretName
											key:  #config._databaseSecretKey
										}
									},
								]
								if len(#config.backup.resources) > 0 {
									resources: #config.backup.resources
								}
								volumeMounts: [
									{name: "scripts", mountPath: "/scripts"},
									{name: "backup-workdir", mountPath: "/backup/out"},
									{name: "backup-tmp", mountPath: "/tmp"},
								]
							},
						]
						containers: [
							{
								name:            "upload"
								image:           #config.backup.images.uploader
								imagePullPolicy: corev1.#PullIfNotPresent
								command: ["/bin/sh", "/scripts/upload-backup.sh"]
								securityContext: #config.backup.securityContext
								env: [
									{name: "MC_CONFIG_DIR", value: "/tmp/.mc"},
									{name: "S3_ENDPOINT", value: #config.backup.s3.endpoint},
									{name: "S3_BUCKET", value: #config.backup.s3.bucket},
									{name: "S3_PREFIX", value: #config.backup.s3.prefix},
									{name: "S3_CREATE_BUCKET_IF_NOT_EXISTS", value: "\(#config.backup.s3.createBucketIfNotExists)"},
									{name: "S3_CREDENTIALS_FROM_POD_IDENTITY", value: "\(#config.backup.s3.credentialsFromPodIdentity)"},
									if #config.backup.s3.credentialsFromPodIdentity {
										{name: "AWS_REGION", value: #config.backup.s3.region}
									},
									if #config.backup.s3.credentialsFromPodIdentity {
										{name: "AWS_DEFAULT_REGION", value: #config.backup.s3.region}
									},
									if !#config.backup.s3.credentialsFromPodIdentity {
										{
											name: "S3_ACCESS_KEY"
											valueFrom: secretKeyRef: {
												name: #config._backupSecretName
												key:  #config.backup.s3.existingSecretAccessKeyKey
											}
										}
									},
									if !#config.backup.s3.credentialsFromPodIdentity {
										{
											name: "S3_SECRET_KEY"
											valueFrom: secretKeyRef: {
												name: #config._backupSecretName
												key:  #config.backup.s3.existingSecretSecretKeyKey
											}
										}
									},
								]
								if len(#config.backup.resources) > 0 {
									resources: #config.backup.resources
								}
								volumeMounts: [
									{name: "scripts", mountPath: "/scripts"},
									{name: "backup-workdir", mountPath: "/backup/out"},
									{name: "backup-tmp", mountPath: "/tmp"},
								]
							},
						]
						volumes: [
							{
								name: "scripts"
								configMap: {
									name:        "\(#config._fullname)-backup-scripts"
									defaultMode: 493 // 0755
								}
							},
							{name: "backup-workdir", emptyDir: {}},
							{name: "backup-tmp", emptyDir: {}},
						]
					}
				}
			}
		}
	}
}
