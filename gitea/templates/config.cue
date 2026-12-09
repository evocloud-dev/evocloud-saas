package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// #Config defines the schema and defaults for the Gitea Timoni module,
// mirroring the Gitea Helm chart values.yaml.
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
	metadata: labels: timoniv1.#Labels
	metadata: annotations?: timoniv1.#Annotations

	// Standard pod label selector.
	selector: timoniv1.#Selector & {#Name: metadata.name}

	// Global values forwarded to dependencies.
	global: *{} | {...}

	// Annotations applied to every resource rendered by the module.
	commonAnnotations: *{} | timoniv1.#Annotations

	// Gitea container image (defaults set in images.cue).
	image!: timoniv1.#Image

	// Image pull secrets.
	imagePullSecrets: *[] | [...corev1.#LocalObjectReference]

	// Override the chart/app name.
	nameOverride: *"" | string

	// Override the full resource name prefix.
	fullnameOverride: *"" | string

	// Number of replicas (Gitea only supports 1 with SQLite).
	replicaCount: *1 | int & >=0

	// Deployment update strategy.
	strategy: appsv1.#DeploymentStrategy & {
		type: *"Recreate" | "RollingUpdate"
	}

	// Additional annotations for the Gitea pod.
	podAnnotations: *{} | timoniv1.#Annotations

	// Core Gitea application settings.
	gitea: {
		appName:             *"Gitea: Git with a cup of tea" | string
		runMode:             *"prod" | "dev" | "test"
		rootUrl:             *"" | string
		sshDomain:           *"" | string
		sshPort:             *2222 | int & >0 & <=65535
		lfsEnabled:          *true | bool
		disableRegistration: *false | bool
		requireSignIn:       *false | bool
		extraEnv:            *[] | [...corev1.#EnvVar]
	}

	// Admin user bootstrap configuration.
	admin: {
		username:       *"" | string
		password:       *"" | string
		email:          *"" | string
		existingSecret: *"" | string
	}

	// Database configuration.
	database: {
		mode: *"auto" | "sqlite" | "external" | "postgresql" | "mysql"
		sqlite: {
			file: *"/var/lib/gitea/data/gitea.db" | string
		}
		external: {
			vendor:                    *"postgres" | "mysql"
			host:                      *"" | string
			port:                      *"" | string | int
			name:                      *"gitea" | string
			username:                  *"gitea" | string
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"database-password" | string
		}
	}

	// PostgreSQL companion configuration (mirrors Helm subchart values for DB wiring).
	postgresql: {
		enabled:      *false | bool
		architecture: *"standalone" | "replication"
		image: {
			repository: *"docker.io/library/postgres" | string
			tag:        *"18.6-trixie" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		auth: {
			database:         *"gitea" | string
			username:         *"gitea" | string
			password:         *"" | string
			postgresPassword: *"" | string
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			fsGroup:             *999 | int
			fsGroupChangePolicy: *"OnRootMismatch" | "Always"
			seccompProfile: {
				type: *"RuntimeDefault" | "Localhost" | "Unconfined"
			}
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			capabilities: {
				drop: *["ALL"] | [...string]
			}
			readOnlyRootFilesystem: *false | bool
			runAsGroup:             *999 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *999 | int
		}
		primary: {
			persistence: {
				enabled: *true | bool
				size:    *"8Gi" | string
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
		}
	}

	// MySQL companion configuration (mirrors Helm subchart values for DB wiring).
	mysql: {
		enabled:      *false | bool
		architecture: *"standalone" | "replication"
		image: {
			repository: *"docker.io/library/mysql" | string
			tag:        *"26.10.0" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		auth: {
			database:            *"gitea" | string
			username:            *"gitea" | string
			password:            *"" | string
			rootPassword:        *"" | string
			replicationPassword: *"" | string
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			fsGroup:             *999 | int
			fsGroupChangePolicy: *"OnRootMismatch" | "Always"
			seccompProfile: {
				type: *"RuntimeDefault" | "Localhost" | "Unconfined"
			}
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			capabilities: {
				drop: *["ALL"] | [...string]
			}
			readOnlyRootFilesystem: *false | bool
			runAsGroup:             *999 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *999 | int
		}
		primary: {
			persistence: {
				enabled: *true | bool
				size:    *"8Gi" | string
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
		}
	}

	// Persistence for /var/lib/gitea and /etc/gitea.
	persistence: {
		enabled:       *true | bool
		storageClass:  *"" | string
		accessMode:    *"ReadWriteOnce" | "ReadOnlyMany" | "ReadWriteMany" | "ReadWriteOncePod"
		size:          *"10Gi" | string
		existingClaim: *"" | string
		annotations:   *{} | timoniv1.#Annotations
	}

	// CPU and memory requests/limits for the Gitea container.
	resources: corev1.#ResourceRequirements & {
		requests: {
			cpu:    *"250m" | string
			memory: *"256Mi" | string
		}
		limits: {
			cpu:    *"1" | string
			memory: *"1Gi" | string
		}
	}

	// Pod-level security context (Pod Security restricted compatible).
	podSecurityContext: corev1.#PodSecurityContext & {
		runAsNonRoot:        *true | bool
		runAsUser:           *1000 | int
		runAsGroup:          *1000 | int
		fsGroup:             *1000 | int
		fsGroupChangePolicy: *"OnRootMismatch" | "Always"
		seccompProfile: {
			type: *"RuntimeDefault" | "Localhost" | "Unconfined"
		}
	}

	// Container-level security context.
	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		capabilities: {
			drop: *["ALL"] | [...string]
		}
		readOnlyRootFilesystem: *false | bool
		runAsNonRoot:           *true | bool
		runAsUser:              *1000 | int
		runAsGroup:             *1000 | int
	}

	// Optional root initContainer to fix PVC ownership.
	volumePermissions: {
		enabled: *false | bool
		image!:  timoniv1.#Image
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			capabilities: {
				add:  *["CHOWN", "FOWNER"] | [...string]
				drop: *["ALL"] | [...string]
			}
			runAsNonRoot: *false | bool
			runAsUser:    *0 | int
		}
	}

	// BusyBox image used for wait-for-db and wait-for-gitea initContainers.
	waitImage!: timoniv1.#Image

	// Probes.
	startupProbe: #ProbeConfig & {
		initialDelaySeconds: *10 | int & >=0
		periodSeconds:       *5 | int & >=1
		timeoutSeconds:      *3 | int & >=1
		failureThreshold:    *30 | int & >=1
	}

	livenessProbe: #ProbeConfig & {
		initialDelaySeconds: *0 | int & >=0
		periodSeconds:       *15 | int & >=1
		timeoutSeconds:      *5 | int & >=1
		failureThreshold:    *3 | int & >=1
	}

	readinessProbe: #ProbeConfig & {
		initialDelaySeconds: *0 | int & >=0
		periodSeconds:       *10 | int & >=1
		timeoutSeconds:      *5 | int & >=1
		failureThreshold:    *3 | int & >=1
	}

	// Application listener ports.
	containerPorts: {
		http: *3000 | int & >0 & <=65535
	}

	// Services.
	service: {
		http: {
			type:            *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
			port:            *3000 | int & >0 & <=65535
			annotations:     *{} | timoniv1.#Annotations
			ipFamilyPolicy?: "SingleStack" | "PreferDualStack" | "RequireDualStack"
			ipFamilies:      *[] | [...("IPv4" | "IPv6")]
		}
		ssh: {
			enabled:         *true | bool
			type:            *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
			port:            *2222 | int & >0 & <=65535
			nodePort:        *"" | "" | (int & >=30000 & <=32767)
			annotations:     *{} | timoniv1.#Annotations
			ipFamilyPolicy?: "SingleStack" | "PreferDualStack" | "RequireDualStack"
			ipFamilies:      *[] | [...("IPv4" | "IPv6")]
		}
	}

	// ServiceAccount.
	serviceAccount: {
		create:                       *false | bool
		name:                         *"" | string
		annotations:                  *{} | timoniv1.#Annotations
		automountServiceAccountToken: *false | bool
	}

	// Scheduled S3 Backup (CronJob + ConfigMap + ServiceAccount).
	backup: {
		enabled:                    *false | bool
		schedule:                   *"0 3 * * *" | string
		suspend:                    *false | bool
		concurrencyPolicy:          *"Forbid" | "Replace" | "Allow"
		successfulJobsHistoryLimit: *3 | int & >=0
		failedJobsHistoryLimit:     *3 | int & >=0
		backoffLimit:               *1 | int & >=0
		archivePrefix:              *"gitea" | string
		images: {
			sqlite:     *"docker.io/library/alpine:3.22" | string
			postgresql: *"docker.io/library/postgres:18.3-alpine" | string
			mysql:      *"docker.io/library/mysql:8.4" | string
			uploader:   *"docker.io/helmforge/mc:1.0.0" | string
		}
		resources?:       corev1.#ResourceRequirements
		scratchSizeLimit: *"2Gi" | string
		serviceAccount: {
			create:                       *true | bool
			name:                         *"" | string
			annotations:                  *{} | timoniv1.#Annotations
			automountServiceAccountToken: *true | bool
		}
		s3: {
			endpoint:                   *"" | string
			bucket:                     *"" | string
			prefix:                     *"gitea" | string
			credentialsFromPodIdentity: *false | bool
			createBucketIfNotExists:    *true | bool
			existingSecret:             *"" | string
			existingSecretAccessKeyKey: *"access-key" | string
			existingSecretSecretKeyKey: *"secret-key" | string
			accessKey:                  *"" | string
			secretKey:                  *"" | string
		}
		database: {
			host:                      *"" | string
			port:                      *"" | string | int
			name:                      *"" | string
			username:                  *"" | string
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"database-password" | string
			postgresDumpArgs:          *"" | string
			mysqlDumpArgs:             *"--single-transaction --quick --skip-lock-tables --no-tablespaces" | string
		}
	}

	// Pod scheduling.
	nodeSelector: *{} | {[string]: string}
	tolerations:  *[] | [...corev1.#Toleration]
	affinity?:    corev1.#Affinity

	// Extra Kubernetes manifests.
	extraManifests: *[] | [...{
		apiVersion: string
		kind:       string
		metadata: {
			name: string
			...
		}
		...
	}]

	// Gateway API HTTPRoute.
	gateway: {
		enabled:     *false | bool
		annotations: *{} | timoniv1.#Annotations
		parentRefs:  *[] | [...#GatewayParentRef]
		hostnames:   *[] | [...string]
		path:        *"/" | string
		pathType:    *"PathPrefix" | "Exact" | "RegularExpression"
		rules:       *[] | [...#GatewayRule]
	}

	// External Secrets Operator integration.
	externalSecrets: {
		enabled:         *false | bool
		apiVersion:      *"external-secrets.io/v1" | string
		refreshInterval: *"0" | string
		secretStoreRef: {
			name: *"" | string
			kind: *"SecretStore" | string
		}
		target: {
			creationPolicy: *"Owner" | string
		}
		data: *[] | [...#ExternalSecretData]
	}

	// =========================================================================
	// Cross-field validations (mirroring Helm templates/_helpers.tpl,
	// httproute.yaml, and externalsecret.yaml)
	// =========================================================================

	_hasExternal:   database.external.host != "" || database.external.existingSecret != ""
	_hasPostgresql: postgresql.enabled
	_hasMysql:      mysql.enabled

	// Auto-mode ambiguity check: at most one database backend may be configured.
	if database.mode == "auto" {
		_validateNoAmbiguousDb: true & !(_hasExternal && _hasPostgresql) & !(_hasExternal && _hasMysql) & !(_hasPostgresql && _hasMysql)
	}
	if database.mode == "sqlite" {
		_validateSqliteExclusive: true & !_hasExternal & !_hasPostgresql & !_hasMysql
	}
	if database.mode == "external" {
		_validateExternalRequired:  true & _hasExternal
		_validateExternalExclusive: true & !_hasPostgresql & !_hasMysql
	}
	if database.mode == "postgresql" {
		_validatePostgresqlRequired:  true & _hasPostgresql
		_validatePostgresqlExclusive: true & !_hasExternal & !_hasMysql
	}
	if database.mode == "mysql" {
		_validateMysqlRequired:  true & _hasMysql
		_validateMysqlExclusive: true & !_hasExternal & !_hasPostgresql
	}

	// Gateway HTTPRoute validation.
	if gateway.enabled {
		_validateGatewayParentRefs: true & (len(gateway.parentRefs) > 0)
	}

	// ExternalSecrets drift guard and required fields validation.
	if externalSecrets.enabled {
		_validateExternalSecretsExistingSecret: true & (admin.existingSecret != "")
		_validateExternalSecretsData:           true & (len(externalSecrets.data) > 0)
		_validateExternalSecretsStoreRef:       true & (externalSecrets.secretStoreRef.name != "")
	}

	// =========================================================================
	// Shared schema types
	// =========================================================================

	// #ProbeConfig defines HTTP probe settings mirroring Helm chart probe values.
	#ProbeConfig: {
		enabled:             *true | bool
		path:                *"/api/healthz" | string
		initialDelaySeconds: int & >=0
		periodSeconds:       int & >=1
		timeoutSeconds:      int & >=1
		failureThreshold:    int & >=1
	}

	// #GatewayParentRef defines a Gateway API parentRef entry.
	#GatewayParentRef: {
		group?:       string
		kind?:        string
		namespace?:   string
		name!:        string & !=""
		sectionName?: string
		port?:        int & >0 & <=65535
	}

	// #GatewayRule defines a Gateway API HTTPRoute rule entry.
	#GatewayRule: {
		matches?: [...{
			path?: {
				type:  *"PathPrefix" | "Exact" | "RegularExpression"
				value: *"/" | string
			}
			...
		}]
		filters?: [...{...}]
		backendRefs?: [...{
			group?:     string
			kind?:      string
			name!:      string
			namespace?: string
			port?:      int & >0 & <=65535
			weight?:    int & >=0
		}]
	}

	// #ExternalSecretData defines a data mapping entry for ExternalSecret.
	#ExternalSecretData: {
		secretKey!: string & !=""
		remoteRef!: {
			key!:      string & !=""
			property?: string
			...
		}
		...
	}

	// =========================================================================
	// Computed helper values (mirroring templates/_helpers.tpl)
	// =========================================================================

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

	#domain: string
	if gitea.sshDomain != "" {
		#domain: gitea.sshDomain
	}
	if gitea.sshDomain == "" {
		#domain: "localhost"
	}

	#fullname: string
	if fullnameOverride != "" {
		#fullname: fullnameOverride
	}
	if fullnameOverride == "" {
		#fullname: metadata.name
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

	// Effective database mode: external | postgresql | mysql | sqlite
	#databaseMode: string
	if database.mode != "auto" {
		#databaseMode: database.mode
	}
	if database.mode == "auto" {
		if _hasExternal {
			#databaseMode: "external"
		}
		if !_hasExternal && _hasPostgresql {
			#databaseMode: "postgresql"
		}
		if !_hasExternal && !_hasPostgresql && _hasMysql {
			#databaseMode: "mysql"
		}
		if !_hasExternal && !_hasPostgresql && !_hasMysql {
			#databaseMode: "sqlite"
		}
	}

	// Database vendor: postgres | mysql | sqlite3
	#databaseVendor: string
	if #databaseMode == "external" {
		#databaseVendor: database.external.vendor
	}
	if #databaseMode == "postgresql" {
		#databaseVendor: "postgres"
	}
	if #databaseMode == "mysql" {
		#databaseVendor: "mysql"
	}
	if #databaseMode == "sqlite" {
		#databaseVendor: "sqlite3"
	}

	// Gitea DB_TYPE
	#dbType: #databaseVendor

	// Database host
	#databaseHost: string
	if #databaseMode == "external" {
		#databaseHost: database.external.host
	}
	if #databaseMode == "postgresql" {
		#databaseHost: "\(metadata.name)-postgresql"
	}
	if #databaseMode == "mysql" {
		#databaseHost: "\(metadata.name)-mysql"
	}
	if #databaseMode == "sqlite" {
		#databaseHost: ""
	}

	// Database port (as string)
	#databasePort: string
	if #databaseMode == "external" {
		if database.external.port != "" {
			#databasePort: "\(database.external.port)"
		}
		if database.external.port == "" {
			if database.external.vendor == "mysql" {
				#databasePort: "3306"
			}
			if database.external.vendor != "mysql" {
				#databasePort: "5432"
			}
		}
	}
	if #databaseMode == "postgresql" {
		#databasePort: "5432"
	}
	if #databaseMode == "mysql" {
		#databasePort: "3306"
	}
	if #databaseMode == "sqlite" {
		#databasePort: ""
	}

	// Database host:port combined
	#dbHostPort: string
	if #databaseHost != "" && #databasePort != "" {
		#dbHostPort: "\(#databaseHost):\(#databasePort)"
	}
	if #databaseHost == "" || #databasePort == "" {
		#dbHostPort: #databaseHost
	}

	// Database name
	#databaseName: string
	if #databaseMode == "external" {
		#databaseName: database.external.name
	}
	if #databaseMode == "postgresql" {
		#databaseName: postgresql.auth.database
	}
	if #databaseMode == "mysql" {
		#databaseName: mysql.auth.database
	}
	if #databaseMode == "sqlite" {
		#databaseName: ""
	}

	// Database username
	#databaseUsername: string
	if #databaseMode == "external" {
		#databaseUsername: database.external.username
	}
	if #databaseMode == "postgresql" {
		#databaseUsername: postgresql.auth.username
	}
	if #databaseMode == "mysql" {
		#databaseUsername: mysql.auth.username
	}
	if #databaseMode == "sqlite" {
		#databaseUsername: ""
	}

	// Database password plain text
	#databasePasswordValue: string
	if #databaseMode == "external" {
		#databasePasswordValue: database.external.password
	}
	if #databaseMode == "postgresql" {
		#databasePasswordValue: postgresql.auth.password
	}
	if #databaseMode == "mysql" {
		#databasePasswordValue: mysql.auth.password
	}
	if #databaseMode == "sqlite" {
		#databasePasswordValue: ""
	}

	// Database secret name and key
	#databaseSecretName: string
	if #databaseMode == "external" && database.external.existingSecret != "" {
		#databaseSecretName: database.external.existingSecret
	}
	if !(#databaseMode == "external" && database.external.existingSecret != "") {
		#databaseSecretName: "\(#fullname)-database"
	}

	#databaseSecretKey: string
	if #databaseMode == "external" && database.external.existingSecret != "" {
		#databaseSecretKey: database.external.existingSecretPasswordKey
	}
	if !(#databaseMode == "external" && database.external.existingSecret != "") {
		#databaseSecretKey: "database-password"
	}

	// Admin secret name
	#adminSecretName: string
	if admin.existingSecret != "" {
		#adminSecretName: admin.existingSecret
	}
	if admin.existingSecret == "" {
		#adminSecretName: "\(#fullname)-admin"
	}

	// PVC claim name
	#pvcName: string
	if persistence.existingClaim != "" {
		#pvcName: persistence.existingClaim
	}
	if persistence.existingClaim == "" {
		#pvcName: "\(#fullname)-data"
	}

	// Backup helpers
	#backupSecretName: string
	if backup.s3.existingSecret != "" {
		#backupSecretName: backup.s3.existingSecret
	}
	if backup.s3.existingSecret == "" {
		#backupSecretName: "\(#fullname)-backup-s3"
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
		#backupDatabasePort: "\(backup.database.port)"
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
	if backup.database.existingSecret == "" && backup.database.password != "" {
		#backupDatabasePasswordSecretName: "\(#fullname)-backup-db"
	}
	if backup.database.existingSecret == "" && backup.database.password == "" {
		#backupDatabasePasswordSecretName: #databaseSecretName
	}

	#backupDatabasePasswordSecretKey: string
	if backup.database.existingSecret != "" {
		#backupDatabasePasswordSecretKey: backup.database.existingSecretPasswordKey
	}
	if backup.database.existingSecret == "" && backup.database.password != "" {
		#backupDatabasePasswordSecretKey: "database-password"
	}
	if backup.database.existingSecret == "" && backup.database.password == "" {
		#backupDatabasePasswordSecretKey: #databaseSecretKey
	}
}

// #Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}

		if config.backup.enabled && config.backup.serviceAccount.create {
			backupSa: #BackupServiceAccount & {#config: config}
		}

		if config.#databaseMode != "sqlite" && !(config.#databaseMode == "external" && config.database.external.existingSecret != "") {
			databaseSecret: #DatabaseSecret & {#config: config}
		}

		if config.admin.username != "" && config.admin.existingSecret == "" {
			adminSecret: #AdminSecret & {#config: config}
		}

		if config.backup.enabled && config.backup.s3.existingSecret == "" {
			backupS3Secret: #BackupS3Secret & {#config: config}
		}

		if config.backup.enabled && config.backup.database.password != "" && config.backup.database.existingSecret == "" {
			backupDbSecret: #BackupDbSecret & {#config: config}
		}

		if config.persistence.enabled && config.persistence.existingClaim == "" {
			pvc: #PVC & {#config: config}
		}

		httpSvc: #HttpService & {#config: config}

		if config.service.ssh.enabled {
			sshSvc: #SshService & {#config: config}
		}

		deploy: #Deployment & {#config: config}

		if config.gateway.enabled {
			httpRoute: #HTTPRoute & {#config: config}
		}

		if config.externalSecrets.enabled {
			externalSecret: #ExternalSecret & {#config: config}
		}

		if config.backup.enabled {
			backupCm:      #BackupConfigMap & {#config: config}
			backupCronJob: #BackupCronJob & {#config: config}
		}

		if config.mysql.enabled {
			mysqlAuthSecret:  #MysqlAuthSecret & {#config: config}
			mysqlConfig:      #MysqlConfigMap & {#config: config}
			mysqlInitdb:      #MysqlInitdbConfigMap & {#config: config}
			mysqlHeadlessSvc: #MysqlHeadlessService & {#config: config}
			mysqlSvc:         #MysqlService & {#config: config}
			mysqlSts:         #MysqlStatefulSet & {#config: config}
		}

		if config.postgresql.enabled {
			postgresqlAuthSecret:  #PostgresqlAuthSecret & {#config: config}
			postgresqlConfig:      #PostgresqlConfigMap & {#config: config}
			postgresqlInitdb:      #PostgresqlInitdbConfigMap & {#config: config}
			postgresqlHeadlessSvc: #PostgresqlHeadlessService & {#config: config}
			postgresqlSvc:         #PostgresqlService & {#config: config}
			postgresqlSts:         #PostgresqlStatefulSet & {#config: config}
		}
	}
}
