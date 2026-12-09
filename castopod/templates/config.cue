package templates

import (
	"crypto/sha256"
	"encoding/hex"
	"list"
	"strings"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// #Config defines the schema and defaults for the Castopod Timoni module,
// mirroring the Castopod Helm chart values and validations.
#Config: {
	// The kubeVersion is set at apply-time via timoni.cue.
	kubeVersion!: string
	// Minimum Kubernetes version matches Chart.yaml kubeVersion (>=1.26.0).
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.26.0"}

	// The moduleVersion is set from the user-supplied module version.
	moduleVersion!: string

	// Common metadata for all resources.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}

	// The labels allows adding `metadata.labels` to all resources.
	// The `app.kubernetes.io/name` and `app.kubernetes.io/version` labels
	// are automatically generated and can't be overwritten.
	metadata: labels: timoniv1.#Labels

	// The annotations allows adding `metadata.annotations` to all resources.
	metadata: annotations?: timoniv1.#Annotations

	// Global values shared across components.
	global: *{} | {...}
	// Override the component name used in resource names.
	nameOverride: *"" | string
	// Override the full name used in resource names.
	fullnameOverride: *"" | string
	// Labels added to every resource created by this module.
	commonLabels: *{} | timoniv1.#Labels
	if len(commonLabels) > 0 {
		metadata: labels: commonLabels
	}
	// Annotations added to every resource created by this module.
	commonAnnotations: *{} | timoniv1.#Annotations
	if len(commonAnnotations) > 0 {
		metadata: annotations: commonAnnotations
	}

	// Selector labels for Deployments and Services.
	selector: timoniv1.#Selector & {#Name: metadata.name}

	// The image allows setting the container image repository,
	// tag, digest and pull policy (pinned release required; floating tags are rejected).
	// The default image repository and tag are set in `images.cue`.
	image!: timoniv1.#Image & {
		tag:       !=""
		_tagLower: strings.ToLower(tag) & !="latest" & !="stable" & !="main" & !="develop" & !="edge" & !="nightly"
	}

	// Image pull secrets for private registries.
	imagePullSecrets?: [...timoniv1.#ObjectReference]

	// Castopod application configuration.
	castopod: {
		// Public base URL with scheme and no trailing slash.
		baseURL: *"" | string
		// Base URL for media files; defaults to baseURL when empty.
		mediaBaseURL: *"" | string
		// FrankenPHP listener inside the container (CADDY_HTTP_PORT, 1024-65535).
		port: *8080 | int & >=1024 & <=65535
		// Admin area path segment.
		adminGateway: *"cp-admin" | string & !=""
		// Authentication area path segment.
		authGateway: *"cp-auth" | string & !=""
		// Extra environment variables for every Castopod container.
		extraEnv: *[] | [...corev1.#EnvVar]

		admin: {
			// Create the instance superadmin during setup when none exists.
			create: *true | bool
			// Superadmin username.
			username: *"admin" | string
			// Superadmin email (used to log in).
			email: *"admin@example.com" | string
			// Superadmin password (at least 8 characters when set).
			password: *"" | string
			// Existing Secret with the superadmin password.
			existingSecret: *"" | string
			// Key in castopod.admin.existingSecret.
			existingSecretPasswordKey: *"admin-password" | string & !=""

			if create {
				username: !=""
				email:    !=""
				if password != "" {
					password: strings.MinRunes(8)
				}
			}
		}
	}

	// Setup init container configuration.
	setup: {
		// Seconds the setup init container waits for MariaDB.
		databaseWaitTimeoutSeconds: *300 | int & >0
		// Resources for the setup init container.
		resources: corev1.#ResourceRequirements & {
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

	// Task scheduler sidecar configuration.
	scheduler: {
		// Run the Castopod task scheduler (spark tasks:run every minute) as a sidecar.
		enabled: *true | bool
		// Resources for the scheduler container.
		resources: corev1.#ResourceRequirements & {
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

	// Analytics configuration.
	analytics: {
		// Analytics salt for hashing (deterministic fallback when empty and existingSecret is empty).
		salt: *"" | string
		// Existing secret containing the analytics salt.
		existingSecret: *"" | string
		// Key in the existing secret.
		existingSecretKey: *"analytics-salt" | string & !=""
	}

	// External database configuration (used when mariadb.enabled is false).
	database: {
		external: {
			host:                      *"" | string
			port:                      *"3306" | string & !=""
			name:                      *"castopod" | string & !=""
			username:                  *"castopod" | string & !=""
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"password" | string & !=""
		}
	}

	// MariaDB component configuration (mirrors Helm mariadb subchart).
	mariadb: {
		enabled:          *true | bool
		architecture:     *"standalone" | string
		nameOverride:     *"" | string
		fullnameOverride: *"" | string
		image!:           timoniv1.#Image
		auth: {
			database:                      *"castopod" | string & !=""
			username:                      *"castopod" | string & !=""
			password:                      *"" | string
			rootPassword:                  *"" | string
			replicationPassword:           *"" | string
			existingSecret:                *"" | string
			existingSecretUserPasswordKey: *"mariadb-user-password" | string & !=""
		}
		persistence: {
			enabled:      *true | bool
			storageClass: *"" | string
			accessMode:   *"ReadWriteOnce" | "ReadWriteOnce" | "ReadOnlyMany" | "ReadWriteMany" | "ReadWriteOncePod"
			size:         *"8Gi" | string & !=""
		}
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"250m" | string
				memory: *"512Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"1Gi" | string
			}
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
			capabilities: {
				drop: *["ALL"] | [...corev1.#Capability]
			}
			readOnlyRootFilesystem: *false | bool
			runAsGroup:             *999 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *999 | int
		}
	}

	if !mariadb.enabled {
		database: external: host: !=""
		if database.external.existingSecret == "" {
			database: external: password: !=""
		}
	}

	// Redis cache component configuration (mirrors Helm redis subchart).
	redis: {
		enabled:          *true | bool
		architecture:     *"standalone" | string
		nameOverride:     *"" | string
		fullnameOverride: *"" | string
		host:             *"" | string
		port:             *"6379" | string & !=""
		image!:           timoniv1.#Image
		auth: {
			// Castopod refuses to start with Redis without a password.
			enabled:                   *true | bool
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"redis-password" | string & !=""
		}
		persistence: {
			enabled:      *true | bool
			storageClass: *"" | string
			accessMode:   *"ReadWriteOnce" | "ReadWriteOnce" | "ReadOnlyMany" | "ReadWriteMany" | "ReadWriteOncePod"
			size:         *"8Gi" | string & !=""
		}
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"250m" | string
				memory: *"256Mi" | string
			}
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			fsGroup: *999 | int
			seccompProfile: {
				type: *"RuntimeDefault" | corev1.#SeccompProfileType
			}
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			capabilities: {
				drop: *["ALL"] | [...corev1.#Capability]
			}
			readOnlyRootFilesystem: *false | bool
			runAsGroup:             *999 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *999 | int
		}
	}

	if redis.enabled {
		redis: auth: enabled: true
	}

	// Persistence configuration for /var/www/html/writable and /var/www/html/public/media.
	persistence: {
		enabled:       *true | bool
		existingClaim: *"" | string
		storageClass:  *"" | string
		accessMode:    *"ReadWriteOnce" | "ReadWriteOnce" | "ReadOnlyMany" | "ReadWriteMany" | "ReadWriteOncePod"
		size:          *"10Gi" | string & !=""
		annotations?:  timoniv1.#Annotations
	}

	// ServiceAccount configuration.
	serviceAccount: {
		create:       *false | bool
		name:         *"" | string
		annotations?: timoniv1.#Annotations
	}

	// Mount the ServiceAccount token in the pod (Castopod does not call the Kubernetes API).
	automountServiceAccountToken: *false | bool

	// Service configuration.
	service: {
		type:         *"ClusterIP" | "ClusterIP" | "NodePort" | "LoadBalancer"
		port:         *80 | int & >0 & <=65535
		annotations?: timoniv1.#Annotations
	}

	// Ingress configuration.
	ingress: {
		enabled:          *false | bool
		ingressClassName: *"traefik" | string
		annotations?:     timoniv1.#Annotations
		hosts:            *[] | [...#IngressHost]
		tls:              *[] | [...#IngressTLS]

		if enabled {
			hosts: [_, ...#IngressHost]
		}
	}

	// Gateway API HTTPRoute configuration.
	gatewayAPI: {
		enabled:    *false | bool
		httpRoutes: *[] | [...#HTTPRouteConfig]

		if enabled {
			httpRoutes: [_, ...#HTTPRouteConfig]
		}
	}

	// Health probes configuration.
	probes: {
		path: *"/healthcheck" | string & !=""
		startup: #ProbeConfig & {
			enabled:             *true | bool
			initialDelaySeconds: *5 | int & >=0
			periodSeconds:       *5 | int & >0
			timeoutSeconds:      *3 | int & >0
			failureThreshold:    *30 | int & >0
		}
		liveness: #ProbeConfig & {
			enabled:             *true | bool
			initialDelaySeconds: *0 | int & >=0
			periodSeconds:       *15 | int & >0
			timeoutSeconds:      *5 | int & >0
			failureThreshold:    *3 | int & >0
		}
		readiness: #ProbeConfig & {
			enabled:             *true | bool
			initialDelaySeconds: *0 | int & >=0
			periodSeconds:       *10 | int & >0
			timeoutSeconds:      *5 | int & >0
			failureThreshold:    *3 | int & >0
		}
	}

	// Number of Castopod replicas (default 1).
	replicas: *1 | int & >0

	// Resources for the main Castopod container.
	resources: corev1.#ResourceRequirements & {
		requests: {
			cpu:    *"250m" | string
			memory: *"512Mi" | string
		}
		limits: {
			cpu:    *"1000m" | string
			memory: *"1Gi" | string
		}
	}

	// Pod security context (the image runs as www-data, uid 33).
	podSecurityContext: corev1.#PodSecurityContext & {
		runAsNonRoot:        *true | bool
		runAsUser:           *33 | int
		runAsGroup:          *33 | int
		fsGroup:             *33 | int
		fsGroupChangePolicy: *"OnRootMismatch" | corev1.#PodFSGroupChangePolicy
		seccompProfile: {
			type: *"RuntimeDefault" | corev1.#SeccompProfileType
		}
	}

	// Container security context for every Castopod container.
	// FrankenPHP carries NET_BIND_SERVICE file capability.
	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		capabilities: {
			drop: *["ALL"] | [...corev1.#Capability]
			add:  *["NET_BIND_SERVICE"] | [...corev1.#Capability]
		}
	}

	// S3 backup CronJob configuration.
	backup: {
		enabled:                    *false | bool
		schedule:                   *"0 3 * * *" | string & !=""
		suspend:                    *false | bool
		concurrencyPolicy:          *"Forbid" | "Forbid" | "Replace" | "Allow"
		successfulJobsHistoryLimit: *3 | int & >=0
		failedJobsHistoryLimit:     *3 | int & >=0
		backoffLimit:               *1 | int & >=0
		archivePrefix:              *"castopod" | string & !=""

		serviceAccount: {
			create:                       *true | bool
			name:                         *"" | string
			annotations?:                 timoniv1.#Annotations
			automountServiceAccountToken: *false | bool
		}

		images: {
			archiver!: timoniv1.#Image
			uploader!: timoniv1.#Image
		}

		resources?: corev1.#ResourceRequirements

		s3: {
			endpoint:                   *"" | string
			bucket:                     *"" | string
			prefix:                     *"castopod" | string
			createBucketIfNotExists:    *true | bool
			existingSecret:             *"" | string
			existingSecretAccessKeyKey: *"access-key" | string & !=""
			existingSecretSecretKeyKey: *"secret-key" | string & !=""
			accessKey:                  *"" | string
			secretKey:                  *"" | string
			region:                     *"" | string
			credentialsFromPodIdentity: *false | bool
		}

		if enabled {
			s3: {
				endpoint: !=""
				bucket:   !=""
			}
			if !s3.credentialsFromPodIdentity && s3.existingSecret == "" {
				s3: {
					accessKey: !=""
					secretKey: !=""
				}
			}
		}
	}

	// Scheduling and pod customization.
	nodeSelector?:              {[string]: string}
	tolerations?:               [...corev1.#Toleration]
	affinity?:                  corev1.#Affinity
	topologySpreadConstraints?: [...corev1.#TopologySpreadConstraint]
	priorityClassName:          *"" | string
	terminationGracePeriodSeconds: *30 | int & >=0

	podLabels?: timoniv1.#Labels
	if podLabels != _|_ {
		_podLabelsValid: true & (podLabels["app.kubernetes.io/name"] == _|_ && podLabels["app.kubernetes.io/instance"] == _|_)
	}
	podAnnotations?: timoniv1.#Annotations

	// Extra volumes, mounts, and arbitrary extra Kubernetes manifests.
	extraVolumes:      *[] | [...corev1.#Volume]
	extraVolumeMounts: *[] | [...corev1.#VolumeMount]
	extraManifests: *[] | [...{
		apiVersion: string & !=""
		kind:       string & !=""
		metadata: {
			name: string & !=""
			...
		}
		...
	}]

	// =========================================================================
	// Computed internal helpers (mirroring Helm _helpers.tpl)
	// =========================================================================

	_serviceAccountName: string
	if serviceAccount.create {
		if serviceAccount.name != "" {
			_serviceAccountName: serviceAccount.name
		}
		if serviceAccount.name == "" {
			_serviceAccountName: metadata.name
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

	_mariadbFullname: string
	if mariadb.fullnameOverride != "" {
		_mariadbFullname: mariadb.fullnameOverride
	}
	if mariadb.fullnameOverride == "" {
		let _mName = [if mariadb.nameOverride != "" {mariadb.nameOverride}, "mariadb"][0]
		if strings.Contains(metadata.name, _mName) {
			_mariadbFullname: metadata.name
		}
		if !strings.Contains(metadata.name, _mName) {
			_mariadbFullname: "\(metadata.name)-\(_mName)"
		}
	}

	_redisFullname: string
	if redis.fullnameOverride != "" {
		_redisFullname: redis.fullnameOverride
	}
	if redis.fullnameOverride == "" {
		let _rName = [if redis.nameOverride != "" {redis.nameOverride}, "redis"][0]
		if strings.Contains(metadata.name, _rName) {
			_redisFullname: metadata.name
		}
		if !strings.Contains(metadata.name, _rName) {
			_redisFullname: "\(metadata.name)-\(_rName)"
		}
	}

	_dbHost: [if mariadb.enabled {_mariadbFullname}, database.external.host][0]
	_dbPort: [if mariadb.enabled {"3306"}, database.external.port][0]
	_dbName: [if mariadb.enabled {mariadb.auth.database}, database.external.name][0]
	_dbUsername: [if mariadb.enabled {mariadb.auth.username}, database.external.username][0]

	_dbSecretName: string
	if mariadb.enabled {
		if mariadb.auth.existingSecret != "" {
			_dbSecretName: mariadb.auth.existingSecret
		}
		if mariadb.auth.existingSecret == "" {
			_dbSecretName: "\(_mariadbFullname)-auth"
		}
	}
	if !mariadb.enabled {
		if database.external.existingSecret != "" {
			_dbSecretName: database.external.existingSecret
		}
		if database.external.existingSecret == "" {
			_dbSecretName: "\(metadata.name)-db"
		}
	}

	_dbSecretPasswordKey: string
	if mariadb.enabled {
		_dbSecretPasswordKey: mariadb.auth.existingSecretUserPasswordKey
	}
	if !mariadb.enabled {
		if database.external.existingSecret != "" {
			_dbSecretPasswordKey: database.external.existingSecretPasswordKey
		}
		if database.external.existingSecret == "" {
			_dbSecretPasswordKey: "password"
		}
	}

	_mariadbRootPasswordValue: [
		if mariadb.auth.rootPassword != "" {mariadb.auth.rootPassword},
		strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/mariadb-root-password")), 0, 32),
	][0]
	_mariadbUserPasswordValue: [
		if mariadb.auth.password != "" {mariadb.auth.password},
		strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/mariadb-user-password")), 0, 32),
	][0]
	_mariadbReplicationPasswordValue: [
		if mariadb.auth.replicationPassword != "" {mariadb.auth.replicationPassword},
		strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/mariadb-replication-password")), 0, 32),
	][0]

	_redisHost: [if redis.host != "" {redis.host}, "\(_redisFullname)-client"][0]
	_redisPort: redis.port
	_redisSecretName: [if redis.auth.existingSecret != "" {redis.auth.existingSecret}, "\(_redisFullname)-auth"][0]
	_redisSecretKey: redis.auth.existingSecretPasswordKey
	_redisPasswordValue: [
		if redis.auth.password != "" {redis.auth.password},
		strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/redis-password")), 0, 32),
	][0]

	// Public base URL: explicit value, first Ingress host, first HTTPRoute hostname, or localhost.
	_hasIngressHost:  ingress.enabled && len(ingress.hosts) > 0
	_hasGatewayHost:  bool
	if gatewayAPI.enabled && len(gatewayAPI.httpRoutes) > 0 {
		_hasGatewayHost: len(gatewayAPI.httpRoutes[0].hostnames) > 0
	}
	if !gatewayAPI.enabled || len(gatewayAPI.httpRoutes) == 0 {
		_hasGatewayHost: false
	}

	_baseURL: string & =~"^https?://[^/]+(/.*[^/])?$"
	if castopod.baseURL != "" {
		_baseURL: castopod.baseURL
	}
	if castopod.baseURL == "" && _hasIngressHost {
		if len(ingress.tls) > 0 {
			_baseURL: "https://\(ingress.hosts[0].host)"
		}
		if len(ingress.tls) == 0 {
			_baseURL: "http://\(ingress.hosts[0].host)"
		}
	}
	if castopod.baseURL == "" && !_hasIngressHost && _hasGatewayHost {
		_baseURL: "https://\(gatewayAPI.httpRoutes[0].hostnames[0])"
	}
	if castopod.baseURL == "" && !_hasIngressHost && !_hasGatewayHost {
		_baseURL: "http://localhost:8080"
	}

	_adminSecretName: [if castopod.admin.existingSecret != "" {castopod.admin.existingSecret}, "\(metadata.name)-admin"][0]
	_adminSecretKey: [if castopod.admin.existingSecret != "" {castopod.admin.existingSecretPasswordKey}, "admin-password"][0]
	_adminPasswordValue: [
		if castopod.admin.password != "" {castopod.admin.password},
		strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/admin-password")), 0, 32),
	][0]

	_analyticsSecretName: [if analytics.existingSecret != "" {analytics.existingSecret}, "\(metadata.name)-analytics"][0]
	_analyticsSecretKey: [if analytics.existingSecret != "" {analytics.existingSecretKey}, "analytics-salt"][0]
	_analyticsSaltValue: [
		if analytics.salt != "" {analytics.salt},
		hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/analytics-salt")),
	][0]

	_pvcName: [if persistence.existingClaim != "" {persistence.existingClaim}, "\(metadata.name)-data"][0]

	_backupSecretName: [if backup.s3.existingSecret != "" {backup.s3.existingSecret}, "\(metadata.name)-backup"][0]
	_backupServiceAccountName: string
	if backup.serviceAccount.create {
		if backup.serviceAccount.name != "" {
			_backupServiceAccountName: backup.serviceAccount.name
		}
		if backup.serviceAccount.name == "" {
			_backupServiceAccountName: "\(metadata.name)-backup"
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

	_runtimeEnv: list.Concat([
		[
			{
				name:  "CADDY_HTTP_PORT"
				value: "\(castopod.port)"
			},
			{
				name:  "HEALTHCHECK_PATH"
				value: probes.path
			},
		],
		castopod.extraEnv,
	])

	_dataMounts: [
		{
			name:      "data"
			mountPath: "/var/www/html/writable"
		},
		{
			name:      "data"
			mountPath: "/var/www/html/public/media"
			subPath:   "public-media"
		},
		{
			name:      "env"
			mountPath: "/var/www/html/.env"
			subPath:   ".env"
			readOnly:  true
		},
	]

	_setupEnv: list.Concat([
		[
			{
				name:  "DATABASE_WAIT_TIMEOUT"
				value: "\(setup.databaseWaitTimeoutSeconds)"
			},
			{
				name:  "CP_BASEURL"
				value: _baseURL
			},
			if castopod.mediaBaseURL != "" {
				{
					name:  "CP_MEDIA_BASEURL"
					value: castopod.mediaBaseURL
				}
			},
			if strings.HasPrefix(_baseURL, "http://") {
				{
					name:  "CP_DISABLE_HTTPS"
					value: "1"
				}
			},
			{
				name:  "CP_ADMIN_GATEWAY"
				value: castopod.adminGateway
			},
			{
				name:  "CP_AUTH_GATEWAY"
				value: castopod.authGateway
			},
			{
				name:  "CP_DATABASE_HOSTNAME"
				value: _dbHost
			},
			{
				name:  "CP_DATABASE_PORT"
				value: _dbPort
			},
			{
				name:  "CP_DATABASE_NAME"
				value: _dbName
			},
			{
				name:  "CP_DATABASE_USERNAME"
				value: _dbUsername
			},
			{
				name: "CP_DATABASE_PASSWORD"
				valueFrom: secretKeyRef: {
					name: _dbSecretName
					key:  _dbSecretPasswordKey
				}
			},
			{
				name: "CP_ANALYTICS_SALT"
				valueFrom: secretKeyRef: {
					name: _analyticsSecretName
					key:  _analyticsSecretKey
				}
			},
			if redis.enabled {
				{
					name:  "CP_REDIS_HOST"
					value: _redisHost
				}
			},
			if redis.enabled {
				{
					name:  "CP_REDIS_PORT"
					value: _redisPort
				}
			},
			if redis.enabled {
				{
					name: "CP_REDIS_PASSWORD"
					valueFrom: secretKeyRef: {
						name: _redisSecretName
						key:  _redisSecretKey
					}
				}
			},
			{
				name:  "CASTOPOD_ADMIN_CREATE"
				value: "\(castopod.admin.create)"
			},
			if castopod.admin.create {
				{
					name:  "CASTOPOD_ADMIN_USERNAME"
					value: castopod.admin.username
				}
			},
			if castopod.admin.create {
				{
					name:  "CASTOPOD_ADMIN_EMAIL"
					value: castopod.admin.email
				}
			},
			if castopod.admin.create {
				{
					name: "CASTOPOD_ADMIN_PASSWORD"
					valueFrom: secretKeyRef: {
						name: _adminSecretName
						key:  _adminSecretKey
					}
				}
			},
		],
		_runtimeEnv,
	])
}

// #Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.mariadb.enabled {
			if config.mariadb.auth.existingSecret == "" {
				"mariadb-secret": #MariaDBSecret & {#config: config}
			}
			"mariadb-config":   #MariaDBConfigMap & {#config: config}
			"mariadb-initdb":   #MariaDBInitDBConfigMap & {#config: config}
			"mariadb-headless": #MariaDBHeadlessService & {#config: config}
			"mariadb-svc":      #MariaDBService & {#config: config}
			"mariadb-sts":      #MariaDBStatefulSet & {#config: config}
		}

		if config.redis.enabled {
			if config.redis.auth.enabled && config.redis.auth.existingSecret == "" {
				"redis-secret": #RedisSecret & {#config: config}
			}
			"redis-config":   #RedisConfigMap & {#config: config}
			"redis-headless": #RedisHeadlessService & {#config: config}
			"redis-client":   #RedisClientService & {#config: config}
			"redis-sts":      #RedisStatefulSet & {#config: config}
		}

		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}

		if config.analytics.existingSecret == "" {
			"analytics-secret": #AnalyticsSecret & {#config: config}
		}

		if config.castopod.admin.create && config.castopod.admin.existingSecret == "" {
			"admin-secret": #AdminSecret & {#config: config}
		}

		if !config.mariadb.enabled && config.database.external.existingSecret == "" && config.database.external.password != "" {
			"db-secret": #DatabaseSecret & {#config: config}
		}

		if config.persistence.enabled && config.persistence.existingClaim == "" {
			pvc: #PersistentVolumeClaim & {#config: config}
		}

		svc:    #Service & {#config: config}
		deploy: #Deployment & {#config: config}

		if config.ingress.enabled {
			ingress: #Ingress & {#config: config}
		}

		if config.gatewayAPI.enabled {
			for idx, route in config.gatewayAPI.httpRoutes {
				let _rName = [if route.name != "" {"\(config.metadata.name)-\(route.name)"}, config.metadata.name][0]
				"httproute-\(_rName)": #HTTPRoute & {
					#config: config
					#route:  route
					#name:   _rName
				}
			}
		}

		if config.backup.enabled {
			if config.backup.serviceAccount.create {
				"backup-sa": #BackupServiceAccount & {#config: config}
			}
			if config.backup.s3.existingSecret == "" && !config.backup.s3.credentialsFromPodIdentity {
				"backup-secret": #BackupSecret & {#config: config}
			}
			"backup-scripts": #BackupConfigMap & {#config: config}
			"backup-cronjob": #BackupCronJob & {#config: config}
		}
	}
}

// =============================================================================
// Supporting schemas and helpers
// =============================================================================

#IngressPath: {
	path:     *"/" | string & !=""
	pathType: *"Prefix" | "Exact" | "Prefix" | "ImplementationSpecific"
}

#IngressHost: {
	host: string & !=""
	paths: *[{
		path:     "/"
		pathType: "Prefix"
	}] | [...#IngressPath]
}

#IngressTLS: {
	hosts:      [...string]
	secretName: string & !=""
}

#HTTPRouteParentRef: {
	group?:       string
	kind?:        string
	namespace?:   string
	name:         string & !=""
	sectionName?: string
	port?:        int & >0 & <=65535
}

#HTTPRouteBackendRef: {
	group?:     string
	kind?:      string
	name:       string & !=""
	namespace?: string
	port?:      int & >0 & <=65535
	weight?:    int & >=0 & <=1000000
}

#HTTPRouteRule: {
	matches?:            [...{...}]
	filters?:            [...{...}]
	backendRefs?:        [...#HTTPRouteBackendRef]
	omitDefaultBackend?: *false | bool
}

#HTTPRouteConfig: {
	name:         *"" | string
	labels?:      timoniv1.#Labels
	annotations?: timoniv1.#Annotations
	parentRefs:   [_, ...#HTTPRouteParentRef]
	hostnames:    *[] | [...string]
	rules:        *[] | [...#HTTPRouteRule]
}

#ProbeConfig: {
	enabled:             *true | bool
	initialDelaySeconds: int & >=0
	periodSeconds:       int & >0
	timeoutSeconds:      int & >0
	failureThreshold:    int & >0
}

// #MergeAnnotations merges common annotations with resource-specific annotations
// where specific annotations take precedence on duplicate keys.
#MergeAnnotations: {
	#common?:   timoniv1.#Annotations
	#specific?: timoniv1.#Annotations

	annotations: {
		if #common != _|_ {
			for k, v in #common {
				if #specific == _|_ {
					(k): v
				}
				if #specific != _|_ {
					if #specific[k] == _|_ {
						(k): v
					}
				}
			}
		}
		if #specific != _|_ {
			for k, v in #specific {
				(k): v
			}
		}
	}
	#hasAnnotations: len(annotations) > 0
}
