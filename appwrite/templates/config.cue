package templates

import (
	"list"
	"strings"
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#WorkerConfig: {
	enabled:      *true | bool
	replicaCount: *1 | int & >=0
	resources:    corev1.#ResourceRequirements | *{...}
}

#SchedulerConfig: {
	enabled:   bool
	resources: corev1.#ResourceRequirements | *{...}
}

#ProbeConfig: {
	enabled:             *true | bool
	initialDelaySeconds: int & >=0
	periodSeconds:       int & >=1
	timeoutSeconds:      int & >=1
	failureThreshold:    int & >=1
}

// Config defines the schema and defaults for the Appwrite Timoni module,
// mirroring the Appwrite Helm chart values.yaml.
#Config: {
	// The kubeVersion is a required field, set at apply-time
	// via timoni.cue by querying the user's Kubernetes API.
	kubeVersion!: string
	// Using the kubeVersion you can enforce a minimum Kubernetes minor version.
	// By default, the minimum Kubernetes version is set to 1.20.
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.20.0"}

	// The moduleVersion is set from the user-supplied module version.
	// This field is used for the `app.kubernetes.io/version` label.
	moduleVersion!: string

	// The Kubernetes metadata common to all resources.
	// The `metadata.name` and `metadata.namespace` fields are
	// set from the user-supplied instance name and namespace.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}

	// The labels allows adding `metadata.labels` to all resources.
	// The `app.kubernetes.io/name` and `app.kubernetes.io/version` labels
	// are automatically generated and can't be overwritten.
	metadata: labels: timoniv1.#Labels

	// The annotations allows adding `metadata.annotations` to all resources.
	metadata: annotations?: timoniv1.#Annotations

	// Naming overrides (mirrors Helm nameOverride / fullnameOverride).
	nameOverride:     *"" | string
	fullnameOverride: *"" | string

	// Labels and annotations added to every resource created by this module.
	commonLabels:      *{[string]: string} | {[string]: string}
	commonAnnotations: *{[string]: string} | {[string]: string}

	// =========================================================================
	// Images
	// =========================================================================

	image!: timoniv1.#Image

	console: {
		containerPort: *3000 | int & >=1 & <=65535
		servicePort:   *80 | int & >=1 & <=65535
		image!:        timoniv1.#Image
		resources: corev1.#ResourceRequirements | *{
			requests: {
				cpu:    *"50m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
	}

	initImage: timoniv1.#Image & {
		repository: *"docker.io/library/busybox" | string
		tag:        *"1.37" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}

	imagePullSecrets: *[...corev1.#LocalObjectReference] | [...corev1.#LocalObjectReference]

	// =========================================================================
	// Appwrite Configuration
	// =========================================================================

	appwrite: {
		locale:                   *"en" | string
		domain:                   *"" | string
		openSslKeyV1:             *"" | string
		jwtSecret:                *"" | string
		existingSecret:           *"" | string
		existingSecretOpenSslKey: *"appwrite-openssl-key" | string
		existingSecretJwtKey:     *"appwrite-jwt-secret" | string

		logging: {
			provider:  *"" | "default" | "sentry"
			format:    *"pretty" | "json"
			sentryDsn: *"" | string
			if sentryDsn != "" {
				_validateSentryDsn: true & strings.HasPrefix(sentryDsn, "sentry://")
			}
		}

		smtp: {
			host:                      *"" | string
			port:                      *"" | string | int
			secure:                    *"" | string
			username:                  *"" | string
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"smtp-password" | string
		}

		usageStats: *"disabled" | "enabled"
		graphql:    *"enabled" | "disabled"

		functions: {
			timeout:  *900 | int & >=1
			runtimes: *"" | string
		}

		storage: {
			limit:     *30000000 | int & >=1
			antivirus: *"disabled" | "enabled"
		}

		extraEnv: *[...corev1.#EnvVar] | [...corev1.#EnvVar]
	}

	// =========================================================================
	// Services (API, Realtime)
	// =========================================================================

	api: {
		replicaCount:  *1 | int & >=0
		containerPort: *80 | int & >=1 & <=65535
		resources: corev1.#ResourceRequirements | *{
			requests: {
				cpu:    *"100m" | string
				memory: *"256Mi" | string
			}
			limits: {
				cpu:    *"1000m" | string
				memory: *"1Gi" | string
			}
		}
		nodeSelector:   *{[string]: string} | {[string]: string}
		tolerations:    *[...corev1.#Toleration] | [...corev1.#Toleration]
		affinity?:      corev1.#Affinity
		podAnnotations: *{[string]: string} | {[string]: string}
	}

	realtime: {
		replicaCount:  *1 | int & >=0
		containerPort: *80 | int & >=1 & <=65535
		servicePort:   *80 | int & >=1 & <=65535
		resources: corev1.#ResourceRequirements | *{
			requests: {
				cpu:    *"100m" | string
				memory: *"256Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
		nodeSelector:   *{[string]: string} | {[string]: string}
		tolerations:    *[...corev1.#Toleration] | [...corev1.#Toleration]
		affinity?:      corev1.#Affinity
		podAnnotations: *{[string]: string} | {[string]: string}
	}

	// =========================================================================
	// Workers
	// =========================================================================

	workers: {
		resources: corev1.#ResourceRequirements | *{
			requests: {
				cpu:    *"50m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}

		// Removed upstream in Appwrite 2.0; retained only to reject stale enabled settings.
		audits: {
			enabled: *false | false
		}

		jobs:           #WorkerConfig
		screenshots:    #WorkerConfig
		executions:     #WorkerConfig & {enabled: *false | bool}
		notifications:  #WorkerConfig
		webhooks:       #WorkerConfig
		deletes:        #WorkerConfig
		databases:      #WorkerConfig
		builds:         #WorkerConfig
		certificates:   #WorkerConfig
		functions:      #WorkerConfig
		mails:          #WorkerConfig & {enabled: *false | bool}
		messaging:      #WorkerConfig
		migrations:     #WorkerConfig
		statsResources: #WorkerConfig
		statsUsage:     #WorkerConfig
	}

	// =========================================================================
	// Schedulers, Maintenance, and Tasks
	// =========================================================================

	schedulers: {
		functions: #SchedulerConfig & {
			enabled: *true | bool
			resources: corev1.#ResourceRequirements | *{
				requests: {
					cpu:    *"50m" | string
					memory: *"128Mi" | string
				}
				limits: {
					cpu:    *"250m" | string
					memory: *"256Mi" | string
				}
			}
		}
		messages: #SchedulerConfig & {
			enabled: *true | bool
			resources: corev1.#ResourceRequirements | *{
				requests: {
					cpu:    *"50m" | string
					memory: *"128Mi" | string
				}
				limits: {
					cpu:    *"250m" | string
					memory: *"256Mi" | string
				}
			}
		}
		executions: #SchedulerConfig & {
			enabled: *false | bool
			resources: corev1.#ResourceRequirements | *{
				requests: {
					cpu:    *"50m" | string
					memory: *"128Mi" | string
				}
				limits: {
					cpu:    *"250m" | string
					memory: *"256Mi" | string
				}
			}
		}
	}

	maintenance: {
		enabled: *true | bool
		resources: corev1.#ResourceRequirements | *{
			requests: {
				cpu:    *"50m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"250m" | string
				memory: *"256Mi" | string
			}
		}
	}

	tasks: {
		statsResources: {
			enabled: *true | bool
			resources: corev1.#ResourceRequirements | *{
				requests: {
					cpu:    *"50m" | string
					memory: *"128Mi" | string
				}
				limits: {
					cpu:    *"250m" | string
					memory: *"256Mi" | string
				}
			}
		}
	}

	// =========================================================================
	// Database (MariaDB)
	// =========================================================================

	database: {
		adapter: *"mariadb" | string
		mode:    *"auto" | "external"
		external: {
			host:                      *"" | string
			port:                      *3306 | int & >=1 & <=65535
			rootUser:                  *"root" | string
			rootPassword:              *"" | string
			name:                      *"appwrite" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"mariadb-root-password" | string
		}
	}

	mariadb: {
		enabled:      *true | bool
		architecture: *"standalone" | string
		image!:       timoniv1.#Image
		auth: {
			database:     *"appwrite" | string
			username:     *"appwrite" | string
			password:     *"" | string
			rootPassword: *"" | string
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			fsGroup:             *999 | int
			fsGroupChangePolicy: *"OnRootMismatch" | corev1.#PodFSGroupChangePolicy
			seccompProfile: {
				type: *"RuntimeDefault" | corev1.#SeccompProfileType
			}
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			readOnlyRootFilesystem:   *false | bool
			runAsNonRoot:             *true | bool
			runAsUser:                *999 | int
			runAsGroup:               *999 | int
			capabilities: {
				drop: *["ALL"] | [...corev1.#Capability]
			}
		}
		standalone: {
			persistence: {
				enabled:      *true | bool
				size:         *"8Gi" | string
				storageClass: *"" | string
				accessModes:  *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode]
			}
			resources: corev1.#ResourceRequirements | *{
				requests: {
					cpu:    *"250m" | string
					memory: *"512Mi" | string
				}
				limits: {
					cpu:    *"500m" | string
					memory: *"1Gi" | string
				}
			}
		}
		config: {
			myCnf: *"[mariadbd]\ninnodb_flush_method = fsync\n" | string
		}
	}

	// =========================================================================
	// Cache (Redis)
	// =========================================================================

	cache: {
		mode: *"auto" | "external"
		external: {
			host:                      *"" | string
			port:                      *6379 | int & >=1 & <=65535
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"redis-password" | string
		}
	}

	redis: {
		enabled:      *true | bool
		architecture: *"standalone" | string
		image!:       timoniv1.#Image
		auth: {
			enabled:  *true | bool
			password: *"" | string
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			fsGroup: *999 | int
			seccompProfile: {
				type: *"RuntimeDefault" | corev1.#SeccompProfileType
			}
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			readOnlyRootFilesystem:   *false | bool
			runAsNonRoot:             *true | bool
			runAsUser:                *999 | int
			runAsGroup:               *999 | int
			capabilities: {
				drop: *["ALL"] | [...corev1.#Capability]
			}
		}
		standalone: {
			persistence: {
				enabled:      *true | bool
				size:         *"2Gi" | string
				storageClass: *"" | string
				accessModes:  *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode]
			}
			args: *["--maxmemory", "512mb", "--maxmemory-policy", "allkeys-lru"] | [...string]
			resources: corev1.#ResourceRequirements | *{
				requests: {
					cpu:    *"100m" | string
					memory: *"128Mi" | string
				}
				limits: {
					cpu:    *"500m" | string
					memory: *"512Mi" | string
				}
			}
		}
	}

	// =========================================================================
	// Persistence (Shared Volumes)
	// =========================================================================

	persistence: {
		enabled:      *true | bool
		storageClass: *"" | string
		accessModes:  *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode]
		uploads: size:      *"10Gi" | string
		cache: size:        *"2Gi" | string
		certificates: size: *"1Gi" | string
		functions: size:    *"5Gi" | string
		builds: size:       *"5Gi" | string
		sites: size:        *"5Gi" | string
	}

	// =========================================================================
	// Service
	// =========================================================================

	service: {
		type:           *corev1.#ServiceTypeClusterIP | corev1.#ServiceType
		port:           *80 | int & >=1 & <=65535
		annotations:    *{[string]: string} | {[string]: string}
		ipFamilyPolicy: *"" | corev1.#IPFamilyPolicy
		ipFamilies:     *[...corev1.#IPFamily] | [...corev1.#IPFamily]
	}

	// =========================================================================
	// Service Account
	// =========================================================================

	serviceAccount: {
		create:                       *true | bool
		name:                         *"" | string
		annotations:                  *{[string]: string} | {[string]: string}
		automountServiceAccountToken: *false | bool
	}

	// =========================================================================
	// Security Contexts
	// =========================================================================

	podSecurityContext: corev1.#PodSecurityContext & {
		seccompProfile: {
			type: *"RuntimeDefault" | corev1.#SeccompProfileType
		}
	}

	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		readOnlyRootFilesystem:   *false | bool
		capabilities: {
			drop: *["ALL"] | [...corev1.#Capability]
		}
	}

	// =========================================================================
	// Probes
	// =========================================================================

	livenessProbe: #ProbeConfig & {
		enabled:             *true | bool
		initialDelaySeconds: *30 | int & >=0
		periodSeconds:       *20 | int & >=1
		timeoutSeconds:      *5 | int & >=1
		failureThreshold:    *6 | int & >=1
	}

	readinessProbe: #ProbeConfig & {
		enabled:             *true | bool
		initialDelaySeconds: *15 | int & >=0
		periodSeconds:       *10 | int & >=1
		timeoutSeconds:      *5 | int & >=1
		failureThreshold:    *6 | int & >=1
	}

	startupProbe: #ProbeConfig & {
		enabled:             *true | bool
		initialDelaySeconds: *10 | int & >=0
		periodSeconds:       *10 | int & >=1
		timeoutSeconds:      *5 | int & >=1
		failureThreshold:    *30 | int & >=1
	}

	// =========================================================================
	// Backup (MariaDB via mysqldump to S3)
	// =========================================================================

	backup: {
		enabled:                    *false | bool
		schedule:                   *"0 3 * * *" | string
		suspend:                    *false | bool
		concurrencyPolicy:          *"Forbid" | "Allow" | "Replace"
		successfulJobsHistoryLimit: *3 | int & >=0
		failedJobsHistoryLimit:     *3 | int & >=0
		backoffLimit:               *1 | int & >=0
		archivePrefix:              *"appwrite" | string

		images: {
			mariadb:  *"docker.io/library/mariadb:11.8.9-noble" | string
			uploader: *"docker.io/helmforge/mc:1.0.0" | string
		}

		resources: corev1.#ResourceRequirements | *{...}

		serviceAccount: {
			create:                       *true | bool
			name:                         *"" | string
			annotations:                  *{[string]: string} | {[string]: string}
			automountServiceAccountToken: *false | bool
		}

		podSecurityContext: corev1.#PodSecurityContext & {
			runAsNonRoot: *true | bool
			runAsUser:    *1000 | int
			runAsGroup:   *1000 | int
			fsGroup:      *1000 | int
			seccompProfile: {
				type: *"RuntimeDefault" | corev1.#SeccompProfileType
			}
		}

		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			readOnlyRootFilesystem:   *true | bool
			capabilities: {
				drop: *["ALL"] | [...corev1.#Capability]
			}
		}

		database: {
			mysqldumpArgs: *["--single-transaction", "--routines", "--triggers"] | [...string]
		}

		s3: {
			endpoint:                   *"" | string
			region:                     *"" | string
			bucket:                     *"" | string
			prefix:                     *"appwrite" | string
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

	// =========================================================================
	// Scheduling
	// =========================================================================

	nodeSelector:                  *{[string]: string} | {[string]: string}
	tolerations:                   *[...corev1.#Toleration] | [...corev1.#Toleration]
	affinity?:                     corev1.#Affinity
	topologySpreadConstraints:     *[...corev1.#TopologySpreadConstraint] | [...corev1.#TopologySpreadConstraint]
	priorityClassName:             *"" | string
	terminationGracePeriodSeconds: *60 | int & >=0

	// =========================================================================
	// Extra
	// =========================================================================

	extraEnv:          *[...corev1.#EnvVar] | [...corev1.#EnvVar]
	extraVolumes:      *[...corev1.#Volume] | [...corev1.#Volume]
	extraVolumeMounts: *[...corev1.#VolumeMount] | [...corev1.#VolumeMount]

	// =========================================================================
	// Gateway API (HTTPRoute)
	// =========================================================================

	gateway: {
		enabled:     *false | bool
		annotations: *{[string]: string} | {[string]: string}
		hostnames:   *[...string] | [...string]
		parentRefs:  *[...{...}] | [...{...}]
		rules:       *[...{...}] | [...{...}]

		if enabled {
			_validateParentRefs: true & (len(parentRefs) > 0)
		}
	}

	// =========================================================================
	// ExternalSecrets
	// =========================================================================

	externalSecrets: {
		enabled:         *false | bool
		apiVersion:      *"external-secrets.io/v1" | string
		refreshInterval: *"0" | string
		secretStoreRef: {
			name: *"" | string
			kind: *"ClusterSecretStore" | "SecretStore" | string
		}
		target: {
			creationPolicy: *"Owner" | string
		}
		data: *[...{
			secretKey: string
			...
		}] | [...{
			secretKey: string
			...
		}]

		if enabled {
			_validateExistingSecret: true & (appwrite.existingSecret != "")
			_validateStoreName:      true & (secretStoreRef.name != "")
			_validateDataNotEmpty:   true & (len(data) > 0)
			_hasOpensslKey: len([for d in data if d.secretKey == appwrite.existingSecretOpenSslKey {d}]) > 0
			_validateOpensslKey: true & _hasOpensslKey
		}
	}

	// =========================================================================
	// Cross-field Validations (mirrors templates/validate.yaml & _helpers.tpl)
	// =========================================================================

	_allExtraEnv: list.Concat([appwrite.extraEnv, extraEnv])

	// Reject removed Appwrite 2.1 and 2.2 environment variables.
	_removedEnvVars: [
		"_APP_LOGGING_PROVIDER",
		"_APP_LOGGING_CONFIG_REALTIME",
		"_APP_EXPERIMENT_LOGGING_PROVIDER",
		"_APP_EXPERIMENT_LOGGING_CONFIG",
		"_APP_EXECUTIONS_DUAL_WRITE",
		"_APP_MAINTENANCE_RETENTION_USAGE_HOURLY",
		"_APP_CONNECTIONS_DB_LOGS",
	]
	for env in _allExtraEnv {
		_validateNoRemovedEnv: true & !list.Contains(_removedEnvVars, env.name)
	}

	// usageStats=enabled requires _APP_CONNECTIONS_DB_USAGE in extraEnv.
	if appwrite.usageStats == "enabled" {
		_hasUsageDsn: len([for env in _allExtraEnv if env.name == "_APP_CONNECTIONS_DB_USAGE" && (env.value != _|_ || env.valueFrom != _|_) {env}]) > 0
		_validateUsageStats: true & _hasUsageDsn
	}

	// Database mode validation.
	_hasExternalDb: database.external.host != "" || database.external.existingSecret != ""
	if database.mode == "auto" {
		_validateDbNotAmbiguous: true & !(_hasExternalDb && mariadb.enabled)
		_validateDbConfigured:   true & (_hasExternalDb || mariadb.enabled)
	}
	if database.mode == "external" {
		_validateDbExternal: true & _hasExternalDb
	}

	// Cache mode validation.
	_hasExternalCache: cache.external.host != "" || cache.external.existingSecret != ""
	if cache.mode == "auto" {
		_validateCacheNotAmbiguous: true & !(_hasExternalCache && redis.enabled)
		_validateCacheConfigured:   true & (_hasExternalCache || redis.enabled)
	}
	if cache.mode == "external" {
		_validateCacheExternal: true & _hasExternalCache
	}

	// =========================================================================
	// Derived Fields 
	// =========================================================================

	// Naming
	_rawAppName: string
	if nameOverride != "" {
		_rawAppName: nameOverride
	}
	if nameOverride == "" {
		_rawAppName: "appwrite"
	}
	_appName: strings.TrimSuffix(strings.SliceRunes(_rawAppName, 0, list.Min([len(_rawAppName), 63])), "-")

	_rawFullname: string
	if fullnameOverride != "" {
		_rawFullname: fullnameOverride
	}
	if fullnameOverride == "" {
		if strings.Contains(metadata.name, _appName) {
			_rawFullname: metadata.name
		}
		if !strings.Contains(metadata.name, _appName) {
			_rawFullname: "\(metadata.name)-\(_appName)"
		}
	}
	_fullname: strings.TrimSuffix(strings.SliceRunes(_rawFullname, 0, list.Min([len(_rawFullname), 63])), "-")

	// Labels & Annotations
	_selectorLabels: {
		"app.kubernetes.io/name":     _appName
		"app.kubernetes.io/instance": metadata.name
		...
	}

	_labels: {
		for k, v in commonLabels {
			(k): v
		}
		"app.kubernetes.io/name":       _appName
		"app.kubernetes.io/instance":   metadata.name
		"app.kubernetes.io/version":    moduleVersion
		"app.kubernetes.io/managed-by": "timoni"
		"app.kubernetes.io/part-of":    "helmforge"
		...
	}

	_baseAnnotations: {
		if metadata.annotations != _|_ {
			for k, v in metadata.annotations {
				(k): v
			}
		}
		for k, v in commonAnnotations {
			if metadata.annotations == _|_ {
				(k): v
			}
			if metadata.annotations != _|_ && metadata.annotations[k] == _|_ {
				(k): v
			}
		}
	}

	// Service Accounts
	_serviceAccountName: string
	if serviceAccount.create {
		if serviceAccount.name != "" {
			_serviceAccountName: serviceAccount.name
		}
		if serviceAccount.name == "" {
			_serviceAccountName: _fullname
		}
	}
	if !serviceAccount.create {
		if serviceAccount.name != "" {
			_serviceAccountName: serviceAccount.name
		}
		if serviceAccount.name == "" {
			_serviceAccountName: "default"
		}
	}

	_backupServiceAccountName: string
	if backup.serviceAccount.create {
		if backup.serviceAccount.name != "" {
			_backupServiceAccountName: backup.serviceAccount.name
		}
		if backup.serviceAccount.name == "" {
			_backupServiceAccountName: "\(_fullname)-backup"
		}
	}
	if !backup.serviceAccount.create {
		if backup.serviceAccount.name != "" {
			_backupServiceAccountName: backup.serviceAccount.name
		}
		if backup.serviceAccount.name == "" {
			_backupServiceAccountName: "default"
		}
	}

	// Secrets
	_secretName: string
	if appwrite.existingSecret != "" {
		_secretName: appwrite.existingSecret
	}
	if appwrite.existingSecret == "" {
		_secretName: "\(_fullname)-secret"
	}

	_backupSecretName: string
	if backup.s3.existingSecret != "" {
		_backupSecretName: backup.s3.existingSecret
	}
	if backup.s3.existingSecret == "" {
		_backupSecretName: "\(_fullname)-backup"
	}

	// Database
	_databaseMode: "external" | "subchart"
	if database.mode == "external" {
		_databaseMode: "external"
	}
	if database.mode == "auto" {
		if _hasExternalDb {
			_databaseMode: "external"
		}
		if !_hasExternalDb {
			_databaseMode: "subchart"
		}
	}

	_databaseHost: string
	if _databaseMode == "external" {
		_databaseHost: database.external.host
	}
	if _databaseMode == "subchart" {
		_databaseHost: "\(metadata.name)-mariadb"
	}

	_databasePort: string
	if _databaseMode == "external" {
		_databasePort: "\(database.external.port)"
	}
	if _databaseMode == "subchart" {
		_databasePort: "3306"
	}

	_databaseName: string
	if _databaseMode == "external" {
		_databaseName: database.external.name
	}
	if _databaseMode == "subchart" {
		_databaseName: mariadb.auth.database
	}

	_databaseRootUser: string
	if _databaseMode == "external" {
		_databaseRootUser: database.external.rootUser
	}
	if _databaseMode == "subchart" {
		_databaseRootUser: "root"
	}

	_databaseSecretName: string
	if _databaseMode == "external" && database.external.existingSecret != "" {
		_databaseSecretName: database.external.existingSecret
	}
	if _databaseMode == "external" && database.external.existingSecret == "" {
		_databaseSecretName: "\(_fullname)-database"
	}
	if _databaseMode == "subchart" {
		_databaseSecretName: "\(metadata.name)-mariadb-auth"
	}

	_databaseSecretKey: string
	if _databaseMode == "external" && database.external.existingSecret != "" {
		_databaseSecretKey: database.external.existingSecretPasswordKey
	}
	if !(_databaseMode == "external" && database.external.existingSecret != "") {
		_databaseSecretKey: "mariadb-root-password"
	}

	// Cache (Redis)
	_cacheMode: "external" | "subchart"
	if cache.mode == "external" {
		_cacheMode: "external"
	}
	if cache.mode == "auto" {
		if _hasExternalCache {
			_cacheMode: "external"
		}
		if !_hasExternalCache {
			_cacheMode: "subchart"
		}
	}

	_redisHost: string
	if _cacheMode == "external" {
		_redisHost: cache.external.host
	}
	if _cacheMode == "subchart" {
		_redisHost: "\(metadata.name)-redis-client"
	}

	_redisPort: string
	if _cacheMode == "external" {
		_redisPort: "\(cache.external.port)"
	}
	if _cacheMode == "subchart" {
		_redisPort: "6379"
	}

	_redisSecretName: string
	if _cacheMode == "external" && cache.external.existingSecret != "" {
		_redisSecretName: cache.external.existingSecret
	}
	if _cacheMode == "external" && cache.external.existingSecret == "" {
		_redisSecretName: "\(_fullname)-redis"
	}
	if _cacheMode == "subchart" {
		_redisSecretName: "\(metadata.name)-redis-auth"
	}

	_redisSecretKey: string
	if _cacheMode == "external" && cache.external.existingSecret != "" {
		_redisSecretKey: cache.external.existingSecretPasswordKey
	}
	if !(_cacheMode == "external" && cache.external.existingSecret != "") {
		_redisSecretKey: "redis-password"
	}

	// Domain
	_domain: string
	if appwrite.domain != "" {
		_domain: appwrite.domain
	}
	if appwrite.domain == "" {
		if gateway.enabled && len(gateway.hostnames) > 0 {
			_domain: gateway.hostnames[0]
		}
		if !(gateway.enabled && len(gateway.hostnames) > 0) {
			_domain: "localhost"
		}
	}

	// SMTP Secret Name
	_smtpSecretName: string
	if appwrite.smtp.existingSecret != "" {
		_smtpSecretName: appwrite.smtp.existingSecret
	}
	if appwrite.smtp.existingSecret == "" {
		_smtpSecretName: _secretName
	}

	// Shared Environment Variables
	_baseEnv: [
		{name: "_APP_ENV", value: "production"},
		{name: "_APP_LOCALE", value: appwrite.locale},
		{name: "_APP_DOMAIN", value: _domain},
		{name: "_APP_DOMAIN_TARGET", value: _domain},
		{name: "_APP_DOMAIN_FUNCTIONS", value: _domain},
		{name: "_APP_CONSOLE_WHITELIST_ROOT", value: "enabled"},
		{
			name: "_APP_OPENSSL_KEY_V1"
			valueFrom: secretKeyRef: {
				name: _secretName
				key:  appwrite.existingSecretOpenSslKey
			}
		},
		{name: "_APP_REDIS_HOST", value: _redisHost},
		{name: "_APP_REDIS_PORT", value: _redisPort},
		{
			name: "REDIS_PASS"
			valueFrom: secretKeyRef: {
				name: _redisSecretName
				key:  _redisSecretKey
			}
		},
		{name: "_APP_REDIS_PASS", value: "$(REDIS_PASS)"},
		{name: "DB_USER", value: _databaseRootUser},
		{
			name: "DB_PASS"
			valueFrom: secretKeyRef: {
				name: _databaseSecretName
				key:  _databaseSecretKey
			}
		},
		{name: "_APP_DB_ADAPTER", value: database.adapter},
		{name: "_APP_DB_HOST", value: _databaseHost},
		{name: "_APP_DB_PORT", value: _databasePort},
		{name: "_APP_DB_SCHEMA", value: _databaseName},
		{name: "_APP_DB_USER", value: "$(DB_USER)"},
		{name: "_APP_DB_PASS", value: "$(DB_PASS)"},
		{name: "_APP_USAGE_STATS", value: appwrite.usageStats},
		{name: "_APP_DOCUMENTSDB", value: "disabled"},
		{name: "_APP_VECTORSDB", value: "disabled"},
		{name: "_APP_EMBEDDING", value: "disabled"},
		{name: "_APP_GRAPHQL_MAX_BATCH_SIZE", value: "10"},
		{name: "_APP_GRAPHQL_MAX_COMPLEXITY", value: "250"},
		{name: "_APP_GRAPHQL_MAX_DEPTH", value: "3"},
		{name: "_APP_LOGGING_FORMAT", value: appwrite.logging.format},
	]

	_sentryEnv: [...corev1.#EnvVar]
	if appwrite.logging.sentryDsn != "" {
		_sentryEnv: [{name: "_APP_LOGGING_CONFIG", value: appwrite.logging.sentryDsn}]
	}
	if appwrite.logging.sentryDsn == "" {
		_sentryEnv: []
	}

	_smtpEnv: [...corev1.#EnvVar]
	if appwrite.smtp.host != "" {
		_smtpBase: [
			{name: "_APP_SMTP_HOST", value: appwrite.smtp.host},
			{name: "_APP_SMTP_PORT", value: "\(appwrite.smtp.port)"},
			{name: "_APP_SMTP_SECURE", value: appwrite.smtp.secure},
			{name: "_APP_SMTP_USERNAME", value: appwrite.smtp.username},
		]
		if appwrite.smtp.password != "" || appwrite.smtp.existingSecret != "" {
			_smtpEnv: list.Concat([_smtpBase, [
				{
					name: "_APP_SMTP_PASSWORD"
					valueFrom: secretKeyRef: {
						name: _smtpSecretName
						key:  appwrite.smtp.existingSecretPasswordKey
					}
				},
			]])
		}
		if !(appwrite.smtp.password != "" || appwrite.smtp.existingSecret != "") {
			_smtpEnv: _smtpBase
		}
	}
	if appwrite.smtp.host == "" {
		_smtpEnv: []
	}

	_storageFunctionsEnv: [
		{name: "_APP_STORAGE_LIMIT", value: "\(appwrite.storage.limit)"},
		{name: "_APP_STORAGE_ANTIVIRUS", value: appwrite.storage.antivirus},
		{name: "_APP_FUNCTIONS_TIMEOUT", value: "\(appwrite.functions.timeout)"},
	]

	_runtimesEnv: [...corev1.#EnvVar]
	if appwrite.functions.runtimes != "" {
		_runtimesEnv: [{name: "_APP_FUNCTIONS_RUNTIMES", value: appwrite.functions.runtimes}]
	}
	if appwrite.functions.runtimes == "" {
		_runtimesEnv: []
	}

	_commonEnv: list.Concat([
		_baseEnv,
		_sentryEnv,
		_smtpEnv,
		_storageFunctionsEnv,
		_runtimesEnv,
		appwrite.extraEnv,
		extraEnv,
	])

	// Shared Volume Mounts & Volumes
	_sharedVolumeMounts: list.Concat([
		[
			{name: "uploads", mountPath: "/storage/uploads"},
			{name: "cache", mountPath: "/storage/cache"},
			{name: "certificates", mountPath: "/storage/certificates"},
			{name: "functions", mountPath: "/storage/functions"},
			{name: "builds", mountPath: "/storage/builds"},
			{name: "sites", mountPath: "/storage/sites"},
		],
		extraVolumeMounts,
	])

	_baseVolumes: [...corev1.#Volume]
	if persistence.enabled {
		_baseVolumes: [
			{name: "uploads", persistentVolumeClaim: claimName: "\(_fullname)-uploads"},
			{name: "cache", persistentVolumeClaim: claimName: "\(_fullname)-cache"},
			{name: "certificates", persistentVolumeClaim: claimName: "\(_fullname)-certificates"},
			{name: "functions", persistentVolumeClaim: claimName: "\(_fullname)-functions"},
			{name: "builds", persistentVolumeClaim: claimName: "\(_fullname)-builds"},
			{name: "sites", persistentVolumeClaim: claimName: "\(_fullname)-sites"},
		]
	}
	if !persistence.enabled {
		_baseVolumes: [
			{name: "uploads", emptyDir: {}},
			{name: "cache", emptyDir: {}},
			{name: "certificates", emptyDir: {}},
			{name: "functions", emptyDir: {}},
			{name: "builds", emptyDir: {}},
			{name: "sites", emptyDir: {}},
		]
	}

	_sharedVolumes: list.Concat([_baseVolumes, extraVolumes])

	// Shared Init Containers
	_initContainers: [
		{
			name:            "wait-for-db"
			image:           initImage.reference
			imagePullPolicy: initImage.pullPolicy
			command: ["sh", "-c"]
			args: [
				"""
				until nc -z -w2 \(_databaseHost) \(_databasePort); do
				  echo "waiting for database";
				  sleep 2;
				done
				""",
			]
			securityContext: {
				allowPrivilegeEscalation: false
				readOnlyRootFilesystem:   true
				capabilities: drop: ["ALL"]
			}
		},
		{
			name:            "wait-for-redis"
			image:           initImage.reference
			imagePullPolicy: initImage.pullPolicy
			command: ["sh", "-c"]
			args: [
				"""
				until nc -z -w2 \(_redisHost) \(_redisPort); do
				  echo "waiting for redis";
				  sleep 2;
				done
				""",
			]
			securityContext: {
				allowPrivilegeEscalation: false
				readOnlyRootFilesystem:   true
				capabilities: drop: ["ALL"]
			}
		},
	]

	let _appImage = image
	_initContainersWithSchema: list.Concat([_initContainers, [
		{
			name:            "wait-for-appwrite-schema"
			image:           _appImage.reference
			imagePullPolicy: _appImage.pullPolicy
			command: ["php", "-r"]
			args: [
				"""
				$deadline = time() + 300;
				$required = [
				    '_console__metadata',
				    '_console_projects',
				    '_console_schedules',
				    '_console_users',
				    '_console_presenceLogs',
				];
				do {
				    try {
				        $dsn = sprintf(
				            'mysql:host=%s;port=%s;charset=utf8mb4',
				            getenv('_APP_DB_HOST'),
				            getenv('_APP_DB_PORT')
				        );
				        $database = new PDO(
				            $dsn,
				            getenv('_APP_DB_USER'),
				            getenv('_APP_DB_PASS'),
				            [PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION]
				        );
				        $placeholders = implode(',', array_fill(0, count($required), '?'));
				        $query = $database->prepare(
				            "SELECT COUNT(*) FROM information_schema.tables "
				            . "WHERE table_schema = ? AND table_name IN ($placeholders)"
				        );
				        $query->execute([getenv('_APP_DB_SCHEMA'), ...$required]);
				        if ((int) $query->fetchColumn() === count($required)) {
				            exit(0);
				        }
				    } catch (Throwable $error) {
				        // The API owns schema creation; retry until it finishes.
				    }
				    sleep(2);
				} while (time() < $deadline);
				fwrite(STDERR, "Appwrite database schema was not ready within 300 seconds\\n");
				exit(1);
				""",
			]
			env: _commonEnv
			securityContext: {
				allowPrivilegeEscalation: false
				readOnlyRootFilesystem:   true
				capabilities: drop: ["ALL"]
			}
		},
	]])
}

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		// ServiceAccount
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}

		// Secrets
		if config.appwrite.existingSecret == "" {
			"secret-appwrite": #AppwriteSecret & {#config: config}
		}
		if config._databaseMode == "external" && config.database.external.existingSecret == "" && config.database.external.rootPassword != "" {
			"secret-database": #DatabaseSecret & {#config: config}
		}
		if config._cacheMode == "external" && config.cache.external.existingSecret == "" && config.cache.external.password != "" {
			"secret-redis": #RedisSecret & {#config: config}
		}
		if config.backup.enabled && config.backup.s3.existingSecret == "" && !config.backup.s3.credentialsFromPodIdentity {
			"secret-backup": #BackupSecret & {#config: config}
		}

		// ExternalSecret
		if config.externalSecrets.enabled {
			"external-secret": #ExternalSecret & {#config: config}
		}

		// PersistentVolumeClaims
		if config.persistence.enabled {
			"pvc-uploads":      #PVC & {#config: config, #volumeName: "uploads", #size: config.persistence.uploads.size}
			"pvc-cache":        #PVC & {#config: config, #volumeName: "cache", #size: config.persistence.cache.size}
			"pvc-certificates": #PVC & {#config: config, #volumeName: "certificates", #size: config.persistence.certificates.size}
			"pvc-functions":    #PVC & {#config: config, #volumeName: "functions", #size: config.persistence.functions.size}
			"pvc-builds":       #PVC & {#config: config, #volumeName: "builds", #size: config.persistence.builds.size}
			"pvc-sites":        #PVC & {#config: config, #volumeName: "sites", #size: config.persistence.sites.size}
		}

		// Services
		"svc-api":      #ServiceAPI & {#config: config}
		"svc-console":  #ServiceConsole & {#config: config}
		"svc-realtime": #ServiceRealtime & {#config: config}

		// Core Deployments
		"deploy-api":      #DeploymentAPI & {#config: config}
		"deploy-console":  #DeploymentConsole & {#config: config}
		"deploy-realtime": #DeploymentRealtime & {#config: config}

		// Worker Deployments
		if config.workers.jobs.enabled {
			"deploy-worker-jobs": #DeploymentWorker & {#config: config, #workerName: "jobs", #entrypoint: "worker-jobs", #workerCfg: config.workers.jobs}
		}
		if config.workers.screenshots.enabled {
			"deploy-worker-screenshots": #DeploymentWorker & {#config: config, #workerName: "screenshots", #entrypoint: "worker-screenshots", #workerCfg: config.workers.screenshots}
		}
		if config.workers.executions.enabled {
			"deploy-worker-executions": #DeploymentWorker & {#config: config, #workerName: "executions", #entrypoint: "worker-executions", #workerCfg: config.workers.executions}
		}
		if config.workers.notifications.enabled {
			"deploy-worker-notifications": #DeploymentWorker & {#config: config, #workerName: "notifications", #entrypoint: "worker-notifications", #workerCfg: config.workers.notifications}
		}
		if config.workers.webhooks.enabled {
			"deploy-worker-webhooks": #DeploymentWorker & {#config: config, #workerName: "webhooks", #entrypoint: "worker-webhooks", #workerCfg: config.workers.webhooks}
		}
		if config.workers.deletes.enabled {
			"deploy-worker-deletes": #DeploymentWorker & {#config: config, #workerName: "deletes", #entrypoint: "worker-deletes", #workerCfg: config.workers.deletes}
		}
		if config.workers.databases.enabled {
			"deploy-worker-databases": #DeploymentWorker & {#config: config, #workerName: "databases", #entrypoint: "worker-databases", #workerCfg: config.workers.databases}
		}
		if config.workers.builds.enabled {
			"deploy-worker-builds": #DeploymentWorker & {#config: config, #workerName: "builds", #entrypoint: "worker-builds", #workerCfg: config.workers.builds}
		}
		if config.workers.certificates.enabled {
			"deploy-worker-certificates": #DeploymentWorker & {#config: config, #workerName: "certificates", #entrypoint: "worker-certificates", #workerCfg: config.workers.certificates}
		}
		if config.workers.functions.enabled {
			"deploy-worker-functions": #DeploymentWorker & {#config: config, #workerName: "functions", #entrypoint: "worker-functions", #workerCfg: config.workers.functions}
		}
		if config.workers.mails.enabled {
			"deploy-worker-mails": #DeploymentWorker & {#config: config, #workerName: "mails", #entrypoint: "worker-mails", #workerCfg: config.workers.mails}
		}
		if config.workers.messaging.enabled {
			"deploy-worker-messaging": #DeploymentWorker & {#config: config, #workerName: "messaging", #entrypoint: "worker-messaging", #workerCfg: config.workers.messaging}
		}
		if config.workers.migrations.enabled {
			"deploy-worker-migrations": #DeploymentWorker & {#config: config, #workerName: "migrations", #entrypoint: "worker-migrations", #workerCfg: config.workers.migrations}
		}
		if config.workers.statsResources.enabled {
			"deploy-worker-stats-resources": #DeploymentWorker & {#config: config, #workerName: "stats-resources", #entrypoint: "worker-stats-resources", #workerCfg: config.workers.statsResources}
		}
		if config.workers.statsUsage.enabled {
			"deploy-worker-stats-usage": #DeploymentWorker & {#config: config, #workerName: "stats-usage", #entrypoint: "worker-stats-usage", #workerCfg: config.workers.statsUsage}
		}

		// Scheduler Deployments
		if config.schedulers.functions.enabled {
			"deploy-scheduler-functions": #DeploymentScheduler & {#config: config, #schedulerName: "functions", #entrypoint: "schedule-functions", #schedulerCfg: config.schedulers.functions}
		}
		if config.schedulers.messages.enabled {
			"deploy-scheduler-messages": #DeploymentScheduler & {#config: config, #schedulerName: "messages", #entrypoint: "schedule-messages", #schedulerCfg: config.schedulers.messages}
		}
		if config.schedulers.executions.enabled {
			"deploy-scheduler-executions": #DeploymentScheduler & {#config: config, #schedulerName: "executions", #entrypoint: "schedule-executions", #schedulerCfg: config.schedulers.executions}
		}

		// Maintenance Deployment
		if config.maintenance.enabled {
			"deploy-maintenance": #DeploymentMaintenance & {#config: config}
		}

		// Stats Resources Task Deployment
		if config.tasks.statsResources.enabled && config.appwrite.usageStats == "enabled" {
			"deploy-task-stats-resources": #DeploymentTaskStatsResources & {#config: config}
		}

		// Gateway API HTTPRoute
		if config.gateway.enabled {
			httproute: #HTTPRoute & {#config: config}
		}

		// MariaDB resources
		if config.mariadb.enabled {
			"mariadb-secret":       #MariaDBSecret & {#config: config}
			"mariadb-config":       #MariaDBConfigMap & {#config: config}
			"mariadb-initdb":       #MariaDBInitDBConfigMap & {#config: config}
			"mariadb-svc-headless": #MariaDBHeadlessService & {#config: config}
			"mariadb-svc":          #MariaDBService & {#config: config}
			"mariadb-sts":          #MariaDBStatefulSet & {#config: config}
		}

		// Redis resources
		if config.redis.enabled {
			if config.redis.auth.enabled {
				"redis-secret": #RedisAuthSecret & {#config: config}
			}
			"redis-config":       #RedisConfigMap & {#config: config}
			"redis-svc-headless": #RedisHeadlessService & {#config: config}
			"redis-svc-client":   #RedisClientService & {#config: config}
			"redis-sts":          #RedisStatefulSet & {#config: config}
		}

		// Backup resources
		if config.backup.enabled {
			if config.backup.serviceAccount.create {
				"backup-sa": #BackupServiceAccount & {#config: config}
			}
			"backup-scripts": #BackupConfigMap & {#config: config}
			"backup-cronjob": #BackupCronJob & {#config: config}
		}
	}
}
