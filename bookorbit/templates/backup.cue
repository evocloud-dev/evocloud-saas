package templates

import (
	batchv1 "k8s.io/api/batch/v1"
	corev1 "k8s.io/api/core/v1"
)

#Backup: {
	#config: #Config

	_saName: string
	if #config.backup.serviceAccount.name != "" {
		_saName: #config.backup.serviceAccount.name
	}
	if #config.backup.serviceAccount.name == "" {
		_saName: "\(#config.metadata.name)-backup"
	}

	_s3SecretName: string
	if #config.backup.s3.existingSecret != "" {
		_s3SecretName: #config.backup.s3.existingSecret
	}
	if #config.backup.s3.existingSecret == "" {
		_s3SecretName: "\(#config.metadata.name)-backup-s3"
	}

	_useExternalDb: #config.database.mode == "external" || (!#config.postgresql.enabled && #config._hasExternalDb)

	_dbSecretName: string
	_dbSecretKey:  string
	if _useExternalDb && #config.database.external.existingSecret != "" {
		_dbSecretName: #config.database.external.existingSecret
		_dbSecretKey:  #config.database.external.existingSecretPasswordKey
	}
	if _useExternalDb && #config.database.external.existingSecret == "" {
		if #config.secrets.existingSecret != "" {
			_dbSecretName: #config.secrets.existingSecret
		}
		if #config.secrets.existingSecret == "" {
			_dbSecretName: "\(#config.metadata.name)-app-secrets"
		}
		_dbSecretKey: "POSTGRES_PASSWORD"
	}
	if !_useExternalDb {
		if #config.postgresql.auth.existingSecret != "" {
			_dbSecretName: #config.postgresql.auth.existingSecret
		}
		if #config.postgresql.auth.existingSecret == "" {
			_dbSecretName: "\(#config.metadata.name)-postgresql"
		}
		_dbSecretKey: "POSTGRES_PASSWORD"
	}

	serviceAccount: corev1.#ServiceAccount & {
		apiVersion: "v1"
		kind:       "ServiceAccount"
		metadata: {
			name:      _saName
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "backup"
			}
			if len(#config.backup.serviceAccount.annotations) > 0 {
				annotations: #config.backup.serviceAccount.annotations
			}
		}
		automountServiceAccountToken: #config.backup.serviceAccount.automountServiceAccountToken
	}

	secret: corev1.#Secret & {
		apiVersion: "v1"
		kind:       "Secret"
		metadata: {
			name:      "\(#config.metadata.name)-backup-s3"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "backup"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		type: "Opaque"
		stringData: {
			(#config.backup.s3.existingSecretAccessKeyKey): #config.backup.s3.accessKey
			(#config.backup.s3.existingSecretSecretKeyKey): #config.backup.s3.secretKey
		}
	}

	configMap: corev1.#ConfigMap & {
		apiVersion: "v1"
		kind:       "ConfigMap"
		metadata: {
			name:      "\(#config.metadata.name)-backup-scripts"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "backup"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		data: {
			"postgres-backup.sh": """
				#!/bin/sh
				set -eu
				timestamp="$(date -u +%Y%m%dT%H%M%SZ)"
				archive="/backup/out/${BACKUP_ARCHIVE_PREFIX}-postgres-${timestamp}.sql.gz"
				mkdir -p /backup/out
				pg_dump \\
				  --host="${POSTGRES_HOST}" \\
				  --port="${POSTGRES_PORT}" \\
				  --username="${POSTGRES_USER}" \\
				  --dbname="${POSTGRES_DB}" \\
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

	cronJob: batchv1.#CronJob & {
		apiVersion: "batch/v1"
		kind:       "CronJob"
		metadata: {
			name:      "\(#config.metadata.name)-backup"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "backup"
			}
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
							labels: #config.selector.labels & {
								"app.kubernetes.io/component": "backup"
							}
							annotations: {
								"seccomp.security.alpha.kubernetes.io/pod":           "runtime/default"
								"container.seccomp.security.alpha.kubernetes.io/pod": "runtime/default"
							}
						}
						spec: corev1.#PodSpec & {
							restartPolicy:                 corev1.#RestartPolicyNever
							serviceAccountName:            _saName
							automountServiceAccountToken:  #config.backup.serviceAccount.automountServiceAccountToken
							terminationGracePeriodSeconds: 60
							securityContext: {
								runAsNonRoot: true
								runAsUser:    1000
								runAsGroup:   1000
								fsGroup:      1000
								seccompProfile: type: "RuntimeDefault"
							}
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
									name:            "postgres-backup"
									image:           #config.backup.images.postgres
									imagePullPolicy: corev1.#PullIfNotPresent
									command: ["/bin/sh", "/scripts/postgres-backup.sh"]
									if len(#config.backup.pgDumpArgs) > 0 {
										args: #config.backup.pgDumpArgs
									}
									envFrom: [
										{
											configMapRef: name: "\(#config.metadata.name)-app-config"
										},
									]
									env: [
										{
											name:  "BACKUP_ARCHIVE_PREFIX"
											value: #config.backup.archivePrefix
										},
										{
											name: "PGPASSWORD"
											valueFrom: secretKeyRef: {
												name: _dbSecretName
												key:  _dbSecretKey
											}
										},
									]
									volumeMounts: [
										{
											name:      "scripts"
											mountPath: "/scripts"
											readOnly:  true
										},
										{
											name:      "backup-work"
											mountPath: "/backup"
										},
									]
									resources: #config.backup.resources
									securityContext: {
										runAsNonRoot:             true
										readOnlyRootFilesystem:   true
										allowPrivilegeEscalation: false
										privileged:               false
										capabilities: drop: ["ALL"]
									}
								},
							]
							containers: [
								{
									name:            "upload-backup"
									image:           #config.backup.images.uploader
									imagePullPolicy: corev1.#PullIfNotPresent
									command: ["/bin/sh", "/scripts/upload-backup.sh"]
									env: [
										{
											name:  "MC_CONFIG_DIR"
											value: "/tmp/.mc"
										},
										{
											name:  "S3_ENDPOINT"
											value: #config.backup.s3.endpoint
										},
										{
											name:  "AWS_REGION"
											value: #config.backup.s3.region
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
										if !#config.backup.s3.credentialsFromPodIdentity {
											{
												name: "S3_ACCESS_KEY"
												valueFrom: secretKeyRef: {
													name: _s3SecretName
													key:  #config.backup.s3.existingSecretAccessKeyKey
												}
											}
										},
										if !#config.backup.s3.credentialsFromPodIdentity {
											{
												name: "S3_SECRET_KEY"
												valueFrom: secretKeyRef: {
													name: _s3SecretName
													key:  #config.backup.s3.existingSecretSecretKeyKey
												}
											}
										},
									]
									volumeMounts: [
										{
											name:      "scripts"
											mountPath: "/scripts"
											readOnly:  true
										},
										{
											name:      "backup-work"
											mountPath: "/backup"
										},
										{
											name:      "tmp"
											mountPath: "/tmp"
										},
									]
									resources: #config.backup.resources
									securityContext: {
										runAsNonRoot:             true
										readOnlyRootFilesystem:   true
										allowPrivilegeEscalation: false
										privileged:               false
										capabilities: drop: ["ALL"]
									}
								},
							]
							volumes: [
								{
									name: "scripts"
									configMap: {
										name:        "\(#config.metadata.name)-backup-scripts"
										defaultMode: 0o555
									}
								},
								{
									name: "backup-work"
									emptyDir: {}
								},
								{
									name: "tmp"
									emptyDir: {}
								},
							]
						}
					}
				}
			}
		}
	}
}
