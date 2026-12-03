package templates

import (
	"strings"
	"uuid"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// #Config defines the schema and defaults for the WordPress Timoni module,
// mirroring the WordPress Helm chart's values.yaml.
#Config: {
	// The kubeVersion is set at apply-time via timoni.cue.
	kubeVersion!: string
	// Minimum Kubernetes version matching Chart.yaml (>=1.26.0).
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.26.0"}

	// The moduleVersion is used for the `app.kubernetes.io/version` label.
	moduleVersion!: string

	// Common Kubernetes metadata.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels: timoniv1.#Labels
	metadata: annotations?: timoniv1.#Annotations

	// Label selector for Deployments, Services, PDBs, NetworkPolicies, and ServiceMonitors.
	selector: timoniv1.#Selector & {#Name: metadata.name}

	// Naming overrides.
	nameOverride:     *"" | string
	fullnameOverride: *"" | string

	// Common labels and annotations applied to every resource.
	commonLabels:      *{} | {[string]: string}
	commonAnnotations: *{} | {[string]: string}

	// Number of WordPress replicas.
	replicaCount: *1 | int & >=0

	// WordPress container image (defaults in images.cue).
	image: {
		timoniv1.#Image
		// Configure a non-default Apache port from /etc/apache2.
		// null auto-enables only for the official image.
		configureApachePort: *null | bool
	}

	// Init container image used to wait for the database TCP port.
	waitForDb: {
		image!: timoniv1.#Image
	}

	// Image pull secrets for private registries.
	imagePullSecrets: *[] | [...corev1.#LocalObjectReference]

	// Container ports.
	containerPorts: {
		http: *80 | int & >0 & <=65535
	}

	// Synchronize WordPress core files from the image into an existing PVC.
	coreSync: {
		enabled:          *true | bool
		allowCustomImage: *false | bool
	}

	// WordPress application configuration.
	wordpress: {
		siteUrl:          *"" | string
		siteTitle:        *"WordPress" | string
		adminUser:        *"admin" | string
		adminPassword:    *"" | string
		adminEmail:       *"admin@example.com" | string
		tablePrefix:      *"wp_" | string
		debug:            *false | bool
		forceSSLAdmin:    *false | bool
		disallowFileEdit: *false | bool
		disableWpCron:    *false | bool
		multisite: {
			enabled: *false | bool
			mode:    *"subdirectory" | "subdomain"
		}
		memoryLimit:    *"" | string
		maxMemoryLimit: *"" | string
		configExtra:    *"" | string
		extraEnv:       *[] | [...corev1.#EnvVar]
		extraEnvFrom:   *[] | [...corev1.#EnvFromSource]
	}

	// Admin credentials.
	admin: {
		existingSecret:            *"" | string
		existingSecretPasswordKey: *"admin-password" | string
	}

	// WordPress WP-CLI bootstrap Job.
	bootstrap: {
		enabled:                 *false | bool
		skipIfInstalled:         *true | bool
		siteUrl:                 *"" | string
		siteTitle:               *"" | string
		adminUser:               *"" | string
		adminEmail:              *"" | string
		permalinkStructure:      *"" | string
		language:                *"" | string
		image!:                  timoniv1.#Image
		backoffLimit:            *1 | int & >=0
		activeDeadlineSeconds:   *180 | int & >0
		ttlSecondsAfterFinished: *300 | int & >=0
		resources?:              corev1.#ResourceRequirements
		podAnnotations:          *{} | {[string]: string}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			runAsNonRoot:             *true | bool
			runAsUser:                *33 | int
			runAsGroup:               *33 | int
			capabilities: {
				drop: *["ALL"] | [...string]
			}
		}
		preferWordPressPodNode: *true | bool
	}

	// Database configuration.
	database: {
		mode: *"auto" | "external" | "mysql"
		external: {
			host:                      *"" | string
			port:                      *3306 | int & >0 & <=65535
			name:                      *"wordpress" | string
			username:                  *"wordpress" | string
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"database-password" | string
		}
	}

	// MySQL subchart/companion connection settings.
	mysql: {
		enabled:      *true | bool
		architecture: *"standalone" | "replication"
		image!:       timoniv1.#Image
		auth: {
			database:            *"wordpress" | string
			username:            *"wordpress" | string
			password:            *"" | string
			rootPassword:        *"" | string
			replicationPassword: *"" | string
		}
		primary: {
			persistence: {
				enabled:      *true | bool
				storageClass: *"" | string
				size:         *"8Gi" | string
			}
			resources?: corev1.#ResourceRequirements
		}
	}

	// Persistence for /var/www/html.
	persistence: {
		enabled:       *true | bool
		storageClass:  *"" | string
		accessMode:    *"ReadWriteOnce" | "ReadOnlyMany" | "ReadWriteMany" | "ReadWriteOncePod"
		size:          *"5Gi" | string
		existingClaim: *"" | string
		annotations:   *{} | {[string]: string}
	}

	// Container resource requirements.
	resources?: corev1.#ResourceRequirements

	// Pod security context.
	podSecurityContext: corev1.#PodSecurityContext & {
		seccompProfile: {
			type: *"RuntimeDefault" | string
		}
	}

	// Container security context.
	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		capabilities: {
			drop: *["ALL"] | [...string]
			add:  *["CHOWN", "DAC_OVERRIDE", "FOWNER", "NET_BIND_SERVICE", "SETGID", "SETUID"] | [...string]
		}
	}

	// HTTP Probes.
	startupProbe: #ProbeConfig & {
		path:                *"/wp-admin/install.php" | string
		initialDelaySeconds: *15 | int & >=0
		periodSeconds:       *10 | int & >0
		timeoutSeconds:      *5 | int & >0
		failureThreshold:    *30 | int & >0
	}
	livenessProbe: #ProbeConfig & {
		path:                *"/wp-login.php" | string
		initialDelaySeconds: *0 | int & >=0
		periodSeconds:       *15 | int & >0
		timeoutSeconds:      *5 | int & >0
		failureThreshold:    *3 | int & >0
	}
	readinessProbe: #ProbeConfig & {
		path:                *"/wp-login.php" | string
		initialDelaySeconds: *0 | int & >=0
		periodSeconds:       *10 | int & >0
		timeoutSeconds:      *5 | int & >0
		failureThreshold:    *3 | int & >0
	}

	// Service configuration.
	service: {
		type:           *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
		port:           *80 | int & >0 & <=65535
		annotations:    *{} | {[string]: string}
		ipFamilyPolicy: *"" | "SingleStack" | "PreferDualStack" | "RequireDualStack"
		ipFamilies:     *[] | [...("IPv4" | "IPv6")]
	}

	// Gateway API HTTPRoute configuration.
	gatewayAPI: {
		enabled:     *false | bool
		apiVersion:  *"gateway.networking.k8s.io/v1" | string
		annotations: *{} | {[string]: string}
		parentRefs: *[] | [...{
			group?:       string
			kind?:        string
			name!:        string
			namespace?:   string
			sectionName?: string
			port?:        int
		}]
		hostnames: *[] | [...string]
		matches: *[{
			path: {
				type:  "PathPrefix"
				value: "/"
			}
		}] | [...{...}]
	}

	// ServiceAccount configuration.
	serviceAccount: {
		create:                       *false | bool
		name:                         *"" | string
		annotations:                  *{} | {[string]: string}
		automountServiceAccountToken: *false | bool
	}

	// HorizontalPodAutoscaler configuration.
	autoscaling: {
		enabled:                           *false | bool
		annotations:                       *{} | {[string]: string}
		minReplicas:                       *2 | int & >=1
		maxReplicas:                       *5 | int & >=1
		targetCPUUtilizationPercentage:    *70 | null | int & >0 & <=100
		targetMemoryUtilizationPercentage: *null | int & >0 & <=100
	}

	// PodDisruptionBudget configuration.
	pdb: {
		enabled:        *false | bool
		annotations:    *{} | {[string]: string}
		minAvailable:   *1 | int | string
		maxUnavailable: *null | int | string
	}

	// WordPress CronJob configuration.
	wpCron: {
		cronJob: {
			enabled:                    *false | bool
			schedule:                   *"*/5 * * * *" | string
			suspend:                    *false | bool
			concurrencyPolicy:          *"Forbid" | "Allow" | "Replace"
			successfulJobsHistoryLimit: *3 | int & >=0
			failedJobsHistoryLimit:     *3 | int & >=0
			backoffLimit:               *1 | int & >=0
			image!:                     timoniv1.#Image
			resources?:                 corev1.#ResourceRequirements
			podAnnotations:             *{} | {[string]: string}
			nodeSelector:               *{} | {[string]: string}
			affinity?:                  corev1.#Affinity
			tolerations:                *[] | [...corev1.#Toleration]
		}
	}

	// Plugins configuration.
	plugins: {
		enabled: *false | bool
		installer: {
			enabled:                 *false | bool
			image!:                  timoniv1.#Image
			backoffLimit:            *1 | int & >=0
			activeDeadlineSeconds:   *60 | int & >0
			ttlSecondsAfterFinished: *300 | int & >=0
			resources?:              corev1.#ResourceRequirements
			podAnnotations:          *{} | {[string]: string}
			securityContext: corev1.#SecurityContext & {
				allowPrivilegeEscalation: *false | bool
				runAsNonRoot:             *true | bool
				runAsUser:                *33 | int
				runAsGroup:               *33 | int
				capabilities: {
					drop: *["ALL"] | [...string]
				}
			}
			preferWordPressPodNode: *true | bool
		}
		items:  *[] | [...#PluginItem]
		custom: *[] | [...#CustomPluginItem]
	}

	// Object cache configuration (Redis or Memcached).
	objectCache: {
		enabled:       *false | bool
		provider:      *"redis" | "memcached"
		installPlugin: *true | bool
		enableDropIn:  *true | bool
		redis: {
			mode:         *"subchart" | "external"
			architecture: *"standalone" | string
			image!:       timoniv1.#Image
			subchart: {
				enabled: *false | bool
			}
			external: {
				host: *"" | string
			}
			port:     *6379 | int & >0 & <=65535
			database: *0 | int & >=0
			prefix:   *"" | string
			client:   *"predis" | string
			scheme:   *"tcp" | string
			maxTtl:   *null | int & >0
			auth: {
				enabled:                   *true | bool
				password:                  *"" | string
				existingSecret:            *"" | string
				existingSecretPasswordKey: *"redis-password" | string
			}
			persistence: {
				enabled:      *true | bool
				storageClass: *"" | string
				size:         *"8Gi" | string
			}
			resources?: corev1.#ResourceRequirements
		}
		memcached: {
			mode:         *"subchart" | "external"
			architecture: *"standalone" | string
			replicaCount: *1 | int & >=1
			image!:       timoniv1.#Image
			subchart: {
				enabled: *false | bool
			}
			external: {
				host: *"" | string
			}
			port:                               *11211 | int & >0 & <=65535
			memoryLimitMB:                      *64 | int & >0
			maxConnections:                     *1024 | int & >0
			threads:                            *4 | int & >0
			maxItemSize:                        *"1m" | string
			pluginSlug:                         *"w3-total-cache" | string
			requiredPhpExtension:               *"memcached" | string
			allowOfficialImageWithoutExtension: *false | bool
			validatePhpExtension:               *true | bool
			resources?:                         corev1.#ResourceRequirements
		}
	}

	// External Secrets Operator configuration.
	externalSecrets: {
		enabled:         *false | bool
		apiVersion:      *"external-secrets.io/v1" | "external-secrets.io/v1"
		refreshInterval: *"1h" | string
		secretStoreRef: {
			name: *"" | string
			kind: *"SecretStore" | "ClusterSecretStore"
		}
		target: {
			creationPolicy: *"Owner" | "Orphan" | "Merge" | "None"
		}
		admin: {
			enabled:           *false | bool
			targetName:        *"" | string
			passwordRemoteRef: #ExternalSecretRemoteRef
		}
		database: {
			enabled:           *false | bool
			targetName:        *"" | string
			passwordRemoteRef: #ExternalSecretRemoteRef
		}
		backup: {
			enabled:            *false | bool
			targetName:         *"" | string
			accessKeyRemoteRef: #ExternalSecretRemoteRef
			secretKeyRemoteRef: #ExternalSecretRemoteRef
		}
	}

	// Prometheus metrics (apache-exporter sidecar + ServiceMonitor).
	metrics: {
		enabled: *false | bool
		image!:  timoniv1.#Image
		port:    *9117 | int & >0 & <=65535
		serviceMonitor: {
			enabled:  *false | bool
			interval: *"30s" | string
			labels:   *{} | {[string]: string}
		}
	}

	// Scheduled S3 Backup CronJob configuration.
	backup: {
		enabled:                    *false | bool
		schedule:                   *"0 3 * * *" | string
		suspend:                    *false | bool
		concurrencyPolicy:          *"Forbid" | "Replace" | "Allow"
		successfulJobsHistoryLimit: *3 | int & >=0
		failedJobsHistoryLimit:     *3 | int & >=0
		backoffLimit:               *1 | int & >=0
		archivePrefix:              *"wordpress" | string
		images: {
			worker!:   string
			archiver!: string
			uploader!: string
		}
		serviceAccount: {
			create:                       *true | bool
			name:                         *"" | string
			annotations:                  *{} | {[string]: string}
			automountServiceAccountToken: *false | bool
		}
		resources?:     corev1.#ResourceRequirements
		podAnnotations: *{} | {[string]: string}
		s3: {
			endpoint:                   *"" | string
			bucket:                     *"" | string
			prefix:                     *"wordpress" | string
			createBucketIfNotExists:    *true | bool
			region:                     *"" | string
			credentialsFromPodIdentity: *false | bool
			existingSecret:             *"" | string
			existingSecretAccessKeyKey: *"access-key" | string
			existingSecretSecretKeyKey: *"secret-key" | string
			accessKey:                  *"" | string
			secretKey:                  *"" | string
		}
		database: {
			host:                      *"" | string
			port:                      *"" | string
			name:                      *"" | string
			username:                  *"" | string
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"database-password" | string
			mysqldumpArgs:             *"--single-transaction --quick --skip-lock-tables --no-tablespaces" | string
		}
	}

	// Custom PHP ini configuration.
	php: {
		ini: *"" | string
	}

	// Scheduling.
	nodeSelector:                  *{} | {[string]: string}
	tolerations:                   *[] | [...corev1.#Toleration]
	affinity?:                     corev1.#Affinity
	topologySpreadConstraints:     *[] | [...corev1.#TopologySpreadConstraint]
	priorityClassName:             *"" | string
	terminationGracePeriodSeconds: *30 | int & >=0

	// Pod-level metadata.
	podLabels:      *{} | {[string]: string}
	podAnnotations: *{} | {[string]: string}

	// Extra pod extensions and arbitrary manifests.
	extraVolumeMounts:   *[] | [...corev1.#VolumeMount]
	extraVolumes:        *[] | [...corev1.#Volume]
	extraInitContainers: *[] | [...corev1.#Container]
	extraContainers:     *[] | [...corev1.#Container]
	extraManifests:      *[] | [...{...}]

	// Reusable schema definitions for #Config fields.
	#ProbeConfig: {
		enabled:             *true | bool
		path:                string
		initialDelaySeconds: int & >=0
		periodSeconds:       int & >0
		timeoutSeconds:      *5 | int & >0
		failureThreshold:    int & >0
	}

	#ExternalSecretRemoteRef: {
		key?:                string
		property?:           string
		version?:            string
		decodingStrategy?:   string
		conversionStrategy?: string
	}

	#PluginItem: {
		slug!:           string & !=""
		activate:        *true | bool
		skipIfInstalled: *true | bool
	}

	#CustomPluginItem: {
		name!:             string & =~"^[a-z0-9]([a-z0-9._-]*[a-z0-9])?$"
		url!:              string & =~"^https?://" & !~"[?#@]"
		sha256!:           string & =~"^[A-Fa-f0-9]{64}$"
		allowInsecureHttp: *false | bool
		activate:          *true | bool
		skipIfInstalled:   *true | bool
		authentication?: {
			existingSecret!: string & !=""
			tokenKey!:       string & !=""
		}
	}

	// =========================================================================
	// Derived configuration values & validations (mirroring _helpers.tpl)
	// =========================================================================

	#fullname: string
	if fullnameOverride != "" {
		#fullname: fullnameOverride
	}
	if fullnameOverride == "" {
		#fullname: metadata.name
	}

	#labels: {
		for k, v in metadata.labels {
			(k): v
		}
		"app.kubernetes.io/part-of": "wordpress"
		for k, v in commonLabels {
			(k): v
		}
	}

	#selectorLabels: selector.labels

	#wordpressSelectorLabels: {
		for k, v in #selectorLabels {
			(k): v
		}
		"app.kubernetes.io/component": "wordpress"
	}

	#mysqlSelectorLabels: {
		for k, v in #selectorLabels {
			(k): v
		}
		"app.kubernetes.io/component": "mysql"
		"app.kubernetes.io/role":      "standalone"
	}

	#redisSelectorLabels: {
		for k, v in #selectorLabels {
			(k): v
		}
		"app.kubernetes.io/component": "redis"
		"app.kubernetes.io/role":      "standalone"
	}

	#memcachedSelectorLabels: {
		for k, v in #selectorLabels {
			(k): v
		}
		"app.kubernetes.io/component": "memcached"
	}

	#commonAnnotations: {
		if metadata.annotations != _|_ {
			for k, v in metadata.annotations if commonAnnotations[k] == _|_ {
				(k): v
			}
		}
		for k, v in commonAnnotations {
			(k): v
		}
	}

	#serviceAccountName: string
	if serviceAccount.create {
		if serviceAccount.name != "" {
			#serviceAccountName: serviceAccount.name
		}
		if serviceAccount.name == "" {
			#serviceAccountName: #fullname
		}
	}
	if !serviceAccount.create {
		if serviceAccount.name != "" {
			#serviceAccountName: serviceAccount.name
		}
		if serviceAccount.name == "" {
			#serviceAccountName: "default"
		}
	}

	#backupServiceAccountName: string
	if backup.serviceAccount.create {
		if backup.serviceAccount.name != "" {
			#backupServiceAccountName: backup.serviceAccount.name
		}
		if backup.serviceAccount.name == "" {
			#backupServiceAccountName: "\(#fullname)-backup"
		}
	}
	if !backup.serviceAccount.create {
		if backup.serviceAccount.name != "" {
			#backupServiceAccountName: backup.serviceAccount.name
		}
		if backup.serviceAccount.name == "" {
			#backupServiceAccountName: "default"
		}
	}

	#coreSyncEnabled: coreSync.enabled

	#apachePortConfigEnabled: bool
	if containerPorts.http == 80 {
		#apachePortConfigEnabled: false
	}
	if containerPorts.http != 80 {
		if image.configureApachePort != null {
			#apachePortConfigEnabled: image.configureApachePort
		}
		if image.configureApachePort == null {
			#apachePortConfigEnabled: true
		}
	}

	#externalSecretAdminEnabled:    externalSecrets.enabled && externalSecrets.admin.enabled
	#externalSecretDatabaseEnabled: externalSecrets.enabled && externalSecrets.database.enabled
	#externalSecretBackupEnabled:   externalSecrets.enabled && externalSecrets.backup.enabled

	_hasExternalDB: database.external.host != "" || database.external.existingSecret != ""
	_hasMysqlDB:    mysql.enabled

	_validateDatabaseMode: true
	if database.mode == "auto" {
		_validateDatabaseMode: (_hasExternalDB || _hasMysqlDB) && !(_hasExternalDB && _hasMysqlDB)
	}
	if database.mode == "external" {
		_validateDatabaseMode: _hasExternalDB && !_hasMysqlDB
	}
	if database.mode == "mysql" {
		_validateDatabaseMode: _hasMysqlDB && !_hasExternalDB
	}

	#databaseMode: "external" | "mysql"
	if database.mode == "auto" {
		if _hasExternalDB {
			#databaseMode: "external"
		}
		if !_hasExternalDB && _hasMysqlDB {
			#databaseMode: "mysql"
		}
	}
	if database.mode != "auto" {
		#databaseMode: database.mode
	}

	#databaseHost: string
	if #databaseMode == "external" {
		#databaseHost: database.external.host
	}
	if #databaseMode == "mysql" {
		#databaseHost: "\(metadata.name)-mysql"
	}

	#databasePort: string
	if #databaseMode == "external" {
		#databasePort: "\(database.external.port)"
	}
	if #databaseMode == "mysql" {
		#databasePort: "3306"
	}

	#databaseName: string
	if #databaseMode == "external" {
		#databaseName: database.external.name
	}
	if #databaseMode == "mysql" {
		#databaseName: mysql.auth.database
	}

	#databaseUsername: string
	if #databaseMode == "external" {
		#databaseUsername: database.external.username
	}
	if #databaseMode == "mysql" {
		#databaseUsername: mysql.auth.username
	}

	#databaseSecretName: string
	if #externalSecretDatabaseEnabled && externalSecrets.database.targetName != "" {
		#databaseSecretName: externalSecrets.database.targetName
	}
	if #externalSecretDatabaseEnabled && externalSecrets.database.targetName == "" {
		#databaseSecretName: "\(#fullname)-database"
	}
	if !#externalSecretDatabaseEnabled && #databaseMode == "external" && database.external.existingSecret != "" {
		#databaseSecretName: database.external.existingSecret
	}
	if !#externalSecretDatabaseEnabled && #databaseMode == "mysql" {
		#databaseSecretName: "\(metadata.name)-mysql-auth"
	}
	if !#externalSecretDatabaseEnabled && #databaseMode == "external" && database.external.existingSecret == "" {
		#databaseSecretName: "\(#fullname)-database"
	}

	#databaseSecretKey: string
	if #databaseMode == "external" && database.external.existingSecret != "" {
		#databaseSecretKey: database.external.existingSecretPasswordKey
	}
	if #databaseMode == "mysql" {
		#databaseSecretKey: "mysql-user-password"
	}
	if #databaseMode == "external" && database.external.existingSecret == "" {
		#databaseSecretKey: "database-password"
	}

	#databasePasswordValue: string
	if #databaseMode == "external" {
		if database.external.password != "" {
			#databasePasswordValue: database.external.password
		}
		if database.external.password == "" {
			#databasePasswordValue: uuid.SHA1(uuid.ns.DNS, "\(metadata.namespace)/\(#fullname)/database")
		}
	}
	if #databaseMode == "mysql" {
		if mysql.auth.password != "" {
			#databasePasswordValue: mysql.auth.password
		}
		if mysql.auth.password == "" {
			#databasePasswordValue: uuid.SHA1(uuid.ns.DNS, "\(metadata.namespace)/\(#fullname)/database")
		}
	}

	#mysqlRootPasswordValue: string
	if mysql.auth.rootPassword != "" {
		#mysqlRootPasswordValue: mysql.auth.rootPassword
	}
	if mysql.auth.rootPassword == "" {
		#mysqlRootPasswordValue: uuid.SHA1(uuid.ns.DNS, "\(metadata.namespace)/\(#fullname)/mysql-root")
	}

	#mysqlReplicationPasswordValue: string
	if mysql.auth.replicationPassword != "" {
		#mysqlReplicationPasswordValue: mysql.auth.replicationPassword
	}
	if mysql.auth.replicationPassword == "" {
		#mysqlReplicationPasswordValue: uuid.SHA1(uuid.ns.DNS, "\(metadata.namespace)/\(#fullname)/mysql-replication")
	}

	#adminSecretName: string
	if #externalSecretAdminEnabled && externalSecrets.admin.targetName != "" {
		#adminSecretName: externalSecrets.admin.targetName
	}
	if #externalSecretAdminEnabled && externalSecrets.admin.targetName == "" {
		#adminSecretName: "\(#fullname)-admin"
	}
	if !#externalSecretAdminEnabled && admin.existingSecret != "" {
		#adminSecretName: admin.existingSecret
	}
	if !#externalSecretAdminEnabled && admin.existingSecret == "" {
		#adminSecretName: "\(#fullname)-admin"
	}

	#adminSecretKey: string
	if admin.existingSecret != "" {
		#adminSecretKey: admin.existingSecretPasswordKey
	}
	if admin.existingSecret == "" {
		#adminSecretKey: "admin-password"
	}

	#adminPasswordValue: string
	if wordpress.adminPassword != "" {
		#adminPasswordValue: wordpress.adminPassword
	}
	if wordpress.adminPassword == "" {
		#adminPasswordValue: uuid.SHA1(uuid.ns.DNS, "\(metadata.namespace)/\(#fullname)/admin")
	}

	#createAdminSecret:    admin.existingSecret == "" && !#externalSecretAdminEnabled
	#createDatabaseSecret: !(#databaseMode == "external" && database.external.existingSecret != "") && !#externalSecretDatabaseEnabled
	#createBackupSecret:   backup.enabled && !backup.s3.credentialsFromPodIdentity && backup.s3.existingSecret == "" && !#externalSecretBackupEnabled
	#createRedisSecret:    #objectCacheRedisEnabled && objectCache.redis.auth.enabled && objectCache.redis.mode == "external" && objectCache.redis.auth.existingSecret == ""

	#pvcClaimName: string
	if persistence.existingClaim != "" {
		#pvcClaimName: persistence.existingClaim
	}
	if persistence.existingClaim == "" {
		#pvcClaimName: #fullname
	}

	#configMapName: "\(#fullname)-config"

	#bootstrapSiteUrl: string
	if bootstrap.siteUrl != "" {
		#bootstrapSiteUrl: bootstrap.siteUrl
	}
	if bootstrap.siteUrl == "" {
		#bootstrapSiteUrl: wordpress.siteUrl
	}

	#bootstrapSiteTitle: string
	if bootstrap.siteTitle != "" {
		#bootstrapSiteTitle: bootstrap.siteTitle
	}
	if bootstrap.siteTitle == "" {
		#bootstrapSiteTitle: wordpress.siteTitle
	}

	#bootstrapAdminUser: string
	if bootstrap.adminUser != "" {
		#bootstrapAdminUser: bootstrap.adminUser
	}
	if bootstrap.adminUser == "" {
		#bootstrapAdminUser: wordpress.adminUser
	}

	#bootstrapAdminEmail: string
	if bootstrap.adminEmail != "" {
		#bootstrapAdminEmail: bootstrap.adminEmail
	}
	if bootstrap.adminEmail == "" {
		#bootstrapAdminEmail: wordpress.adminEmail
	}

	#backupSecretName: string
	if #externalSecretBackupEnabled && externalSecrets.backup.targetName != "" {
		#backupSecretName: externalSecrets.backup.targetName
	}
	if #externalSecretBackupEnabled && externalSecrets.backup.targetName == "" {
		#backupSecretName: "\(#fullname)-backup"
	}
	if !#externalSecretBackupEnabled && backup.s3.existingSecret != "" {
		#backupSecretName: backup.s3.existingSecret
	}
	if !#externalSecretBackupEnabled && backup.s3.existingSecret == "" {
		#backupSecretName: "\(#fullname)-backup"
	}

	#backupDatabaseHost: string
	if backup.database.host != "" {
		#backupDatabaseHost: backup.database.host
	}
	if backup.database.host == "" {
		#backupDatabaseHost: #databaseHost
	}

	#backupDatabasePort: string
	if backup.database.port != "" {
		#backupDatabasePort: backup.database.port
	}
	if backup.database.port == "" {
		#backupDatabasePort: #databasePort
	}

	#backupDatabaseName: string
	if backup.database.name != "" {
		#backupDatabaseName: backup.database.name
	}
	if backup.database.name == "" {
		#backupDatabaseName: #databaseName
	}

	#backupDatabaseUsername: string
	if backup.database.username != "" {
		#backupDatabaseUsername: backup.database.username
	}
	if backup.database.username == "" {
		#backupDatabaseUsername: #databaseUsername
	}

	#backupDatabasePasswordSecretName: string
	if backup.database.existingSecret != "" {
		#backupDatabasePasswordSecretName: backup.database.existingSecret
	}
	if backup.database.existingSecret == "" {
		#backupDatabasePasswordSecretName: #databaseSecretName
	}

	#backupDatabasePasswordSecretKey: string
	if backup.database.existingSecret != "" {
		#backupDatabasePasswordSecretKey: backup.database.existingSecretPasswordKey
	}
	if backup.database.existingSecret == "" {
		#backupDatabasePasswordSecretKey: #databaseSecretKey
	}

	#objectCacheRedisEnabled:     objectCache.enabled && objectCache.provider == "redis"
	#objectCacheMemcachedEnabled: objectCache.enabled && objectCache.provider == "memcached"
	#redisSubchartEnabled:        #objectCacheRedisEnabled && objectCache.redis.mode == "subchart" && objectCache.redis.subchart.enabled
	#memcachedSubchartEnabled:    #objectCacheMemcachedEnabled && objectCache.memcached.mode == "subchart" && objectCache.memcached.subchart.enabled

	#redisSubchartFullname: "\(metadata.name)-redis"

	#redisHost: string
	if objectCache.redis.mode == "external" {
		#redisHost: objectCache.redis.external.host
	}
	if objectCache.redis.mode == "subchart" {
		#redisHost: "\(#redisSubchartFullname)-client"
	}

	#redisSecretName: string
	if objectCache.redis.auth.existingSecret != "" {
		#redisSecretName: objectCache.redis.auth.existingSecret
	}
	if objectCache.redis.auth.existingSecret == "" && objectCache.redis.mode == "external" {
		#redisSecretName: "\(#fullname)-redis-auth"
	}
	if objectCache.redis.auth.existingSecret == "" && objectCache.redis.mode == "subchart" {
		#redisSecretName: "\(#redisSubchartFullname)-auth"
	}

	#redisSecretKey:       objectCache.redis.auth.existingSecretPasswordKey
	#redisPasswordEnabled: #objectCacheRedisEnabled && objectCache.redis.auth.enabled

	#redisSubchartPasswordValue: string
	if objectCache.redis.auth.password != "" {
		#redisSubchartPasswordValue: objectCache.redis.auth.password
	}
	if objectCache.redis.auth.password == "" {
		#redisSubchartPasswordValue: uuid.SHA1(uuid.ns.DNS, "\(metadata.namespace)/\(#redisSubchartFullname)/redis")
	}

	#redisPrefix: string
	if objectCache.redis.prefix != "" {
		#redisPrefix: objectCache.redis.prefix
	}
	if objectCache.redis.prefix == "" {
		#redisPrefix: "\(#fullname):"
	}

	#memcachedSubchartFullname: "\(metadata.name)-memcached"

	#memcachedHost: string
	if objectCache.memcached.mode == "external" {
		#memcachedHost: objectCache.memcached.external.host
	}
	if objectCache.memcached.mode == "subchart" {
		#memcachedHost: #memcachedSubchartFullname
	}

	#objectCachePort: int
	if objectCache.provider == "memcached" {
		#objectCachePort: objectCache.memcached.port
	}
	if objectCache.provider != "memcached" {
		#objectCachePort: objectCache.redis.port
	}

	#pluginsJobEnabled: plugins.enabled && plugins.installer.enabled

	_configLines: [
		if wordpress.forceSSLAdmin {
			"define('FORCE_SSL_ADMIN', true);"
		},
		if wordpress.disallowFileEdit {
			"define('DISALLOW_FILE_EDIT', true);"
		},
		if wordpress.disableWpCron || wpCron.cronJob.enabled {
			"define('DISABLE_WP_CRON', true);"
		},
		if wordpress.multisite.enabled {
			"define('WP_ALLOW_MULTISITE', true);"
		},
		if wordpress.memoryLimit != "" {
			"define('WP_MEMORY_LIMIT', \"\(wordpress.memoryLimit)\");"
		},
		if wordpress.maxMemoryLimit != "" {
			"define('WP_MAX_MEMORY_LIMIT', \"\(wordpress.maxMemoryLimit)\");"
		},
		if #objectCacheRedisEnabled {
			"define('WP_CACHE', true);"
		},
		if #objectCacheRedisEnabled {
			"define('WP_REDIS_CLIENT', \"\(objectCache.redis.client)\");"
		},
		if #objectCacheRedisEnabled {
			"define('WP_REDIS_SCHEME', \"\(objectCache.redis.scheme)\");"
		},
		if #objectCacheRedisEnabled {
			"define('WP_REDIS_HOST', \"\(#redisHost)\");"
		},
		if #objectCacheRedisEnabled {
			"define('WP_REDIS_PORT', \(objectCache.redis.port));"
		},
		if #objectCacheRedisEnabled {
			"define('WP_REDIS_DATABASE', \(objectCache.redis.database));"
		},
		if #objectCacheRedisEnabled {
			"define('WP_REDIS_PREFIX', \"\(#redisPrefix)\");"
		},
		if #objectCacheRedisEnabled && #redisPasswordEnabled {
			"define('WP_REDIS_PASSWORD', getenv('WP_REDIS_PASSWORD'));"
		},
		if #objectCacheRedisEnabled && objectCache.redis.maxTtl != null {
			"define('WP_REDIS_MAXTTL', \(objectCache.redis.maxTtl));"
		},
		if #objectCacheMemcachedEnabled {
			"""
				define('WP_CACHE', true);
				define('WP_CACHE_KEY_SALT', "\(#fullname):");
				global $memcached_servers;
				$memcached_servers = array(
				  'default' => array(
				    "\(#memcachedHost):\(objectCache.memcached.port)"
				  )
				);
				"""
		},
		if wordpress.configExtra != "" {
			wordpress.configExtra
		},
	]
	#generatedConfigExtra: strings.Join(_configLines, "\n")

	// Cross-field validations.
	_validateBackup: true
	if backup.enabled {
		_validateBackup: backup.s3.endpoint != "" &&
			backup.s3.bucket != "" &&
			(#externalSecretBackupEnabled ||
				backup.s3.credentialsFromPodIdentity ||
				backup.s3.existingSecret != "" ||
				(backup.s3.accessKey != "" && backup.s3.secretKey != ""))
	}

	_validateBootstrap: true
	if bootstrap.enabled {
		_validateBootstrap: persistence.enabled && #bootstrapSiteUrl != ""
	}

	_validateGatewayAPI: true
	if gatewayAPI.enabled {
		_validateGatewayAPI: len(gatewayAPI.parentRefs) > 0
	}

	_validateExternalSecrets: true
	if externalSecrets.enabled {
		_validateExternalSecrets: externalSecrets.secretStoreRef.name != ""
	}
	if externalSecrets.admin.enabled {
		_validateExternalSecrets: externalSecrets.enabled && admin.existingSecret == ""
	}
	if externalSecrets.database.enabled {
		_validateExternalSecrets: externalSecrets.enabled && database.external.existingSecret == "" && #databaseMode == "external"
	}
	if externalSecrets.backup.enabled {
		_validateExternalSecrets: externalSecrets.enabled && backup.s3.existingSecret == "" && backup.enabled
	}

	_validatePlugins: true
	if #pluginsJobEnabled {
		_validatePlugins: persistence.enabled
	}
	if objectCache.enabled {
		_validatePlugins: plugins.enabled &&
			(!(objectCache.installPlugin || objectCache.enableDropIn) || plugins.installer.enabled)
	}
	if #objectCacheRedisEnabled {
		if objectCache.redis.mode == "subchart" {
			_validatePlugins: objectCache.redis.subchart.enabled
		}
		if objectCache.redis.mode == "external" {
			_validatePlugins: objectCache.redis.external.host != "" &&
				(!objectCache.redis.auth.enabled || objectCache.redis.auth.existingSecret != "" || objectCache.redis.auth.password != "")
		}
	}
	if #objectCacheMemcachedEnabled {
		if objectCache.memcached.mode == "subchart" {
			_validatePlugins: objectCache.memcached.subchart.enabled
		}
		if objectCache.memcached.mode == "external" {
			_validatePlugins: objectCache.memcached.external.host != ""
		}
	}
}

// #Instance takes the config values and outputs all Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}

		if config.backup.enabled && config.backup.serviceAccount.create {
			backupSa: #BackupServiceAccount & {#config: config}
		}

		if config.#createAdminSecret {
			adminSecret: #AdminSecret & {#config: config}
		}

		if config.#createDatabaseSecret {
			databaseSecret: #DatabaseSecret & {#config: config}
		}

		if config.#createBackupSecret {
			backupSecret: #BackupSecret & {#config: config}
		}

		if config.#createRedisSecret {
			redisSecret: #RedisSecret & {#config: config}
		}

		if config.#externalSecretAdminEnabled {
			externalSecretAdmin: #AdminExternalSecret & {#config: config}
		}

		if config.#externalSecretDatabaseEnabled {
			externalSecretDatabase: #DatabaseExternalSecret & {#config: config}
		}

		if config.#externalSecretBackupEnabled {
			externalSecretBackup: #BackupExternalSecret & {#config: config}
		}

		if config.php.ini != "" {
			cm: #ConfigMap & {#config: config}
		}

		if config.persistence.enabled && config.persistence.existingClaim == "" {
			pvc: #PersistentVolumeClaim & {#config: config}
		}

		svc: #Service & {#config: config}

		deploy: #Deployment & {
			#config: config
			if config.php.ini != "" {
				#cmName: objects.cm.metadata.name
			}
		}

		if config.mysql.enabled {
			mysqlSecret:          #MySQLSecret & {#config: config}
			mysqlConfigMap:       #MySQLConfigMap & {#config: config}
			mysqlInitDBConfigMap: #MySQLInitDBConfigMap & {#config: config}
			mysqlHeadlessService: #MySQLHeadlessService & {#config: config}
			mysqlService:         #MySQLService & {#config: config}
			mysqlStatefulSet: #MySQLStatefulSet & {
				#config: config
				#cmName: objects.mysqlConfigMap.metadata.name
			}
		}

		if config.#redisSubchartEnabled {
			if config.objectCache.redis.auth.enabled && config.objectCache.redis.auth.existingSecret == "" {
				redisSubchartSecret: #RedisSubchartSecret & {#config: config}
			}
			redisConfigMap:       #RedisConfigMap & {#config: config}
			redisHeadlessService: #RedisHeadlessService & {#config: config}
			redisClientService:   #RedisClientService & {#config: config}
			redisStatefulSet:     #RedisStatefulSet & {#config: config}
		}

		if config.#memcachedSubchartEnabled {
			memcachedHeadlessService: #MemcachedHeadlessService & {#config: config}
			memcachedService:         #MemcachedService & {#config: config}
			memcachedStatefulSet:     #MemcachedStatefulSet & {#config: config}
		}

		if config.gatewayAPI.enabled {
			httproute: #HTTPRoute & {#config: config}
		}

		if config.autoscaling.enabled {
			hpa: #HorizontalPodAutoscaler & {#config: config}
		}

		if config.pdb.enabled {
			pdb: #PodDisruptionBudget & {#config: config}
		}

		if config.metrics.enabled && config.metrics.serviceMonitor.enabled {
			serviceMonitor: #ServiceMonitor & {#config: config}
		}

		if config.wpCron.cronJob.enabled {
			wpCronJob: #WpCronJob & {#config: config}
		}

		if config.backup.enabled {
			backupCm:      #BackupConfigMap & {#config: config}
			backupCronJob: #BackupCronJob & {#config: config}
		}

		for i, manifest in config.extraManifests {
			"extra-\(i)": manifest
		}
	}

	bootstrapObjects: {
		if config.bootstrap.enabled {
			bootstrap: #BootstrapJob & {#config: config}
		}
	}

	pluginObjects: {
		if config.#pluginsJobEnabled {
			plugins: #PluginInstallerJob & {#config: config}
		}
	}
}
