package templates

import (
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the Instance values.
#Config: {
	// The kubeVersion is a required field, set at apply-time
	// via timoni.cue by querying the user's Kubernetes API.
	kubeVersion!: string
	// Enforce a minimum Kubernetes minor version.
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.24.0"}

	// The moduleVersion is set from the user-supplied module version.
	moduleVersion!: string

	// The Kubernetes metadata common to all resources.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels: timoniv1.#Labels
	metadata: annotations?: timoniv1.#Annotations

	// The selector allows adding label selectors to Deployments, StatefulSets, Services, and PDBs.
	selector: timoniv1.#Selector & {#Name: metadata.name}

	app: {
		enabled:      *true | bool
		replicaCount: *1 | int & >0
		image: {
			repository: *"ghcr.io/bookorbit/bookorbit" | string
			tag:        *"latest" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		service: {
			type:       *"ClusterIP" | string
			port:       *3000 | int & >0 & <=65535
			targetPort: *3000 | int & >0 & <=65535
		}
		resources: timoniv1.#ResourceRequirements
		healthCheck: {
			enabled:             *true | bool
			path:                *"/api/v1/health" | string
			initialDelaySeconds: *20 | int
			periodSeconds:       *30 | int
			timeoutSeconds:      *5 | int
			failureThreshold:    *3 | int
		}
		podDisruptionBudget: {
			enabled:      *false | bool
			minAvailable: *1 | int
		}
	}

	database: {
		mode: *"auto" | "external"
		external: {
			host:                      *"" | string
			port:                      *5432 | int & >0 & <=65535
			user:                      *"bookorbit" | string
			password:                  *"" | string
			database:                  *"bookorbit" | string
			url:                       *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"POSTGRES_PASSWORD" | string
		}
	}

	postgresql: {
		enabled: *true | bool
		auth: {
			existingSecret: *"" | string
			username:       *"bookorbit" | string
			password:       *"" | string
			database:       *"bookorbit" | string
		}
		primary: {
			image: {
				repository: *"pgvector/pgvector" | string
				tag:        *"pg18-trixie" | string
				pullPolicy: *"IfNotPresent" | "Always" | "Never"
			}
			persistence: {
				enabled:          *true | bool
				size:             *"10Gi" | string
				accessModes:      *["ReadWriteOnce"] | [...string]
				storageClassName: *"" | string
			}
			resources: timoniv1.#ResourceRequirements
		}
		healthCheck: {
			enabled:             *true | bool
			initialDelaySeconds: *20 | int
			periodSeconds:       *10 | int
			timeoutSeconds:      *5 | int
			failureThreshold:    *10 | int
		}
	}

	kokoro: {
		enabled:      *false | bool
		replicaCount: *1 | int & >0
		image: {
			repository: *"ghcr.io/remsky/kokoro-fastapi-cpu" | string
			tag:        *"v0.10.0" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		service: {
			type: *"ClusterIP" | string
			port: *8880 | int & >0 & <=65535
		}
		resources: timoniv1.#ResourceRequirements
		healthCheck: {
			enabled:             *true | bool
			path:                *"/v1/audio/voices" | string
			initialDelaySeconds: *60 | int
			periodSeconds:       *30 | int
			timeoutSeconds:      *10 | int
			failureThreshold:    *5 | int
		}
	}

	readAloudWorker: {
		enabled:      *false | bool
		replicaCount: *1 | int & >0
		image: {
			repository: *"ghcr.io/bookorbit/bookorbit-read-aloud-worker" | string
			tag:        *"latest" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		service: {
			type: *"ClusterIP" | string
			port: *8787 | int & >0 & <=65535
		}
		config: {
			libraryRoots: *"/books" | string
			ctcDevice:    *"auto" | string
			ctcDtype:     *"auto" | string
			ctcBatchSize: *"" | string
			ctcServerUrl: *"" | string
		}
		resources: timoniv1.#ResourceRequirements
		healthCheck: {
			enabled:             *true | bool
			initialDelaySeconds: *60 | int
			periodSeconds:       *30 | int
			timeoutSeconds:      *10 | int
			failureThreshold:    *5 | int
		}
	}

	config: {
		NODE_ENV:                    *"production" | string
		PORT:                        *3000 | int & >0 & <=65535
		POSTGRES_HOST:               *"" | string
		POSTGRES_PORT:               *5432 | int & >0 & <=65535
		APP_URL:                     *"http://bookorbit.local" | string
		CLIENT_URL:                  *"" | string
		TZ:                          *"UTC" | string
		PUID:                        *1000 | int & >=0
		PGID:                        *1000 | int & >=0
		NODE_MAX_OLD_SPACE_SIZE:     *"auto" | string
		BOOK_DOCK_PATH:              *"" | string
		LIBRARY_BROWSE_ROOT:         *"" | string
		DISABLE_LOCAL_AUTH:          *false | bool
		READ_ALOUD_WORKER_URL:       *"" | string
		READ_ALOUD_MAX_OUTPUT_BYTES: *"21474836480" | string
	}

	secrets: {
		existingSecret:                *"" | string
		POSTGRES_PASSWORD:             *"" | string
		JWT_SECRET:                    *"" | string
		SETUP_BOOTSTRAP_TOKEN:         *"" | string
		DATABASE_URL:                  *"" | string
		READ_ALOUD_WORKER_TOKEN:       *"" | string
		READ_ALOUD_CTC_SERVER_API_KEY: *"" | string
		EMAIL_ENCRYPTION_KEY:          *"" | string
		BOOK_REQUEST_ENCRYPTION_KEY:   *"" | string
		AI_ENCRYPTION_KEY:             *"" | string
	}

	storage: {
		books: {
			existingClaim:    *"" | string
			size:             *"50Gi" | string
			accessModes:      *["ReadWriteOnce"] | [...string]
			storageClassName: *"" | string
		}
		data: {
			existingClaim:    *"" | string
			size:             *"10Gi" | string
			accessModes:      *["ReadWriteOnce"] | [...string]
			storageClassName: *"" | string
		}
	}

	securityContext: {
		enabled:                  *true | bool
		readOnlyRootFilesystem:   *true | bool
		allowPrivilegeEscalation: *false | bool
		capabilities: {
			drop: *["ALL"] | [...string]
			add:  *["CHOWN", "DAC_OVERRIDE", "FOWNER", "SETGID", "SETUID"] | [...string]
		}
	}

	httpRoute: {
		enabled:     *false | bool
		annotations: timoniv1.#Annotations
		parentRefs: [...{
			name:        string
			namespace:   *"" | string
			sectionName: *"" | string
		}]
		hostnames: [...string]
		rules: [...{
			matches: [...{
				path: {
					type:  *"PathPrefix" | "Exact" | "RegularExpression"
					value: *"/" | string
				}
			}]
		}]

		if enabled {
			_validateParentRefs: true & (len(parentRefs) > 0)
		}
	}

	externalSecrets: {
		enabled:         *false | bool
		apiVersion:      *"external-secrets.io/v1" | string
		refreshInterval: *"1h" | string
		secretStoreRef: {
			name: *"" | string
			kind: *"ClusterSecretStore" | "SecretStore" | string
		}
		target: {
			creationPolicy: *"Owner" | string
		}
		data: *[] | [...{
			secretKey: string
			...
		}]

		if enabled {
			_validateExistingSecret: true & (secrets.existingSecret != "")
			_validateStoreName:      true & (secretStoreRef.name != "")
			_validateDataNotEmpty:   true & (len(data) > 0)
		}
	}

	backup: {
		enabled:                    *false | bool
		schedule:                   *"0 3 * * *" | string
		suspend:                    *false | bool
		concurrencyPolicy:          *"Forbid" | "Allow" | "Replace"
		successfulJobsHistoryLimit: *3 | int & >=0
		failedJobsHistoryLimit:     *3 | int & >=0
		backoffLimit:               *1 | int & >=0
		archivePrefix:              *"bookorbit" | string
		images: {
			postgres: *"pgvector/pgvector:pg18-trixie" | string
			uploader: *"docker.io/minio/mc:latest" | string
		}
		resources: timoniv1.#ResourceRequirements
		serviceAccount: {
			create:                       *true | bool
			name:                         *"" | string
			annotations:                  timoniv1.#Annotations
			automountServiceAccountToken: *false | bool
		}
		pgDumpArgs: *["--no-owner", "--no-privileges"] | [...string]
		s3: {
			endpoint:                   *"" | string
			region:                     *"us-east-1" | string
			bucket:                     *"" | string
			prefix:                     *"bookorbit" | string
			createBucketIfNotExists:    *true | bool
			existingSecret:             *"" | string
			existingSecretAccessKeyKey: *"access-key" | string
			existingSecretSecretKeyKey: *"secret-key" | string
			accessKey:                  *"" | string
			secretKey:                  *"" | string
			credentialsFromPodIdentity: *false | bool
		}

		if enabled {
			_validateEndpoint: true & (s3.endpoint != "")
			_validateBucket:   true & (s3.bucket != "")
			_validateCreds:    true & (s3.credentialsFromPodIdentity || s3.existingSecret != "" || (s3.accessKey != "" && s3.secretKey != ""))
		}
	}

	// Scheduling and escape hatches.
	nodeSelector:      *{} | {[string]: string}
	tolerations:       *[] | [...corev1.#Toleration]
	affinity?:         corev1.#Affinity
	imagePullSecrets:  *[] | [...corev1.#LocalObjectReference]
	extraEnv:          *[] | [...corev1.#EnvVar]
	extraVolumes:      *[] | [...corev1.#Volume]
	extraVolumeMounts: *[] | [...corev1.#VolumeMount]

	// Cross-field validations.
	_hasExternalDb: database.external.host != "" || database.external.url != "" || database.external.existingSecret != ""
	if database.mode == "auto" {
		_validateDbNotAmbiguous: true & !(_hasExternalDb && postgresql.enabled)
		_validateDbConfigured:   true & (_hasExternalDb || postgresql.enabled)
	}
	if database.mode == "external" {
		_validateDbExternal: true & _hasExternalDb
	}
	if readAloudWorker.enabled {
		_validateReadAloudToken: true & (secrets.READ_ALOUD_WORKER_TOKEN != "" || secrets.existingSecret != "")
	}
}

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		sa: #ServiceAccount & {#config: config}
		if config.storage.books.existingClaim == "" {
			booksPvc: (#Storage & {#config: config}).booksPvc
		}
		if config.storage.data.existingClaim == "" {
			dataPvc: (#Storage & {#config: config}).dataPvc
		}
		if config.secrets.existingSecret == "" && !config.externalSecrets.enabled {
			secret: #AppSecret & {#config: config}
		}
		if config.externalSecrets.enabled {
			extSecret: (#ExternalSecret & {#config: config}).externalSecret
		}
		appCM: #AppConfigMap & {#config: config}
		if config.app.enabled {
			appDep: #BookOrbitAppDeployment & {#config: config}
			appSvc: #BookOrbitAppService & {#config: config}
		}
		if config.app.enabled && config.app.podDisruptionBudget.enabled {
			appPDB: (#BookOrbitAppPDB & {#config: config}).pdb
		}
		if config.httpRoute.enabled {
			appRoute: (#BookOrbitAppHTTPRoute & {#config: config}).httpRoute
		}
		if config.postgresql.enabled && config.database.mode != "external" {
			if config.postgresql.auth.existingSecret == "" {
				pgSec: (#PostgreSQLSecret & {#config: config}).secret
			}
			pgSvc: (#PostgreSQL & {#config: config}).service
			pgHls: (#PostgreSQL & {#config: config}).headlessService
			pgSts: (#PostgreSQL & {#config: config}).statefulSet
		}
		if config.kokoro.enabled {
			kokDep: (#Kokoro & {#config: config}).deployment
			kokSvc: (#Kokoro & {#config: config}).service
		}
		if config.readAloudWorker.enabled {
			raDep: (#ReadAloudWorker & {#config: config}).deployment
			raSvc: (#ReadAloudWorker & {#config: config}).service
		}
		if config.backup.enabled {
			if config.backup.serviceAccount.create {
				backupSA: (#Backup & {#config: config}).serviceAccount
			}
			backupCM: (#Backup & {#config: config}).configMap
			if !config.backup.s3.credentialsFromPodIdentity && config.backup.s3.existingSecret == "" {
				backupSec: (#Backup & {#config: config}).secret
			}
			backupCJ: (#Backup & {#config: config}).cronJob
		}
	}
}
