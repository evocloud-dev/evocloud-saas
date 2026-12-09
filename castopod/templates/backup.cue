package templates

import (
	batchv1 "k8s.io/api/batch/v1"
	corev1 "k8s.io/api/core/v1"
)

#BackupConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-backup-scripts"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	data: {
		"writable-backup.sh": #"""
			#!/bin/sh
			set -eu
			timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
			archive="/backup/out/${BACKUP_ARCHIVE_PREFIX}-writable-${timestamp}.tar.gz"
			mkdir -p /backup/out
			tar czf "${archive}" -C /data/writable .
			printf "%s" "${archive}" > /backup/out/backup-file
			"""#
		"upload-backup.sh": #"""
			#!/bin/sh
			set -eu
			archive="$(cat /backup/out/backup-file)"
			target="backup/${S3_BUCKET}"
			if [ -n "${S3_PREFIX:-}" ]; then
			  target="${target}/${S3_PREFIX}"
			fi
			if [ "${S3_CREDENTIALS_FROM_POD_IDENTITY:-false}" = "true" ]; then
			  export MC_HOST_backup="${S3_ENDPOINT}"
			  sts_domain="amazonaws.com"
			  case "${AWS_REGION:-}" in
			    cn-*) sts_domain="amazonaws.com.cn" ;;
			  esac
			  export MC_STS_ENDPOINT_backup="https://sts.${AWS_REGION:-us-east-1}.${sts_domain}"
			else
			  mc alias set backup "${S3_ENDPOINT}" "${S3_ACCESS_KEY}" "${S3_SECRET_KEY}"
			fi
			if [ "${S3_CREATE_BUCKET_IF_NOT_EXISTS}" = "true" ]; then
			  if [ "${S3_CREDENTIALS_FROM_POD_IDENTITY:-false}" = "true" ]; then
			    mc mb --ignore-existing --region="${AWS_REGION:-us-east-1}" "backup/${S3_BUCKET}"
			  else
			    mc mb --ignore-existing "backup/${S3_BUCKET}"
			  fi
			fi
			mc cp "${archive}" "${target}/"
			"""#
	}
}

#BackupServiceAccount: corev1.#ServiceAccount & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      #config._backupServiceAccountName
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "backup"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
		if #config.backup.serviceAccount.annotations != _|_ && len(#config.backup.serviceAccount.annotations) > 0 {
			annotations: #config.backup.serviceAccount.annotations
		}
	}
	automountServiceAccountToken: #config.backup.serviceAccount.automountServiceAccountToken
}

#BackupCronJob: batchv1.#CronJob & {
	#config:    #Config
	apiVersion: "batch/v1"
	kind:       "CronJob"
	metadata: {
		name:      "\(#config.metadata.name)-backup"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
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
						labels: #config.selector.labels
					}
					spec: corev1.#PodSpec & {
						restartPolicy:                "Never"
						serviceAccountName:           #config._backupServiceAccountName
						automountServiceAccountToken: #config.backup.serviceAccount.automountServiceAccountToken
						securityContext:              #config.podSecurityContext
						if #config.imagePullSecrets != _|_ {
							imagePullSecrets: #config.imagePullSecrets
						}
						if #config.nodeSelector != _|_ {
							nodeSelector: #config.nodeSelector
						}
						if #config.affinity != _|_ {
							affinity: #config.affinity
						}
						if #config.tolerations != _|_ {
							tolerations: #config.tolerations
						}
						initContainers: [
							{
								name:            "writable-backup"
								image:           #config.backup.images.archiver.reference
								imagePullPolicy: #config.backup.images.archiver.pullPolicy
								command: ["/bin/sh", "/scripts/writable-backup.sh"]
								securityContext: #config.securityContext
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
										mountPath: "/data/writable"
										readOnly:  true
									},
								]
							},
						]
						containers: [
							{
								name:            "upload"
								image:           #config.backup.images.uploader.reference
								imagePullPolicy: #config.backup.images.uploader.pullPolicy
								command: ["/bin/sh", "/scripts/upload-backup.sh"]
								securityContext: #config.securityContext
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
										name:  "S3_CREDENTIALS_FROM_POD_IDENTITY"
										value: "\(#config.backup.s3.credentialsFromPodIdentity)"
									},
									if #config.backup.s3.credentialsFromPodIdentity {
										{
											name:  "AWS_REGION"
											value: #config.backup.s3.region
										}
									},
									if #config.backup.s3.credentialsFromPodIdentity {
										{
											name:  "AWS_DEFAULT_REGION"
											value: #config.backup.s3.region
										}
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
								configMap: {
									name:        "\(#config.metadata.name)-backup-scripts"
									defaultMode: 0o755
								}
							},
							{
								name: "backup-workdir"
								emptyDir: {}
							},
							{
								name: "data"
								persistentVolumeClaim: claimName: #config._pvcName
							},
						]
					}
				}
			}
		}
	}
}
