// SPDX-License-Identifier: Apache-2.0
package templates

import (
	"list"
	"strings"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the Papra Timoni module,
// mirroring the Papra Helm chart values.yaml, values.schema.json, and _helpers.tpl.
#Config: {
	// The kubeVersion is set at apply-time by querying the Kubernetes API.
	kubeVersion!: string
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.26.0"}

	// Module version for labels.
	moduleVersion!: string

	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels: timoniv1.#Labels & {
		"app.kubernetes.io/part-of":  *"helmforge" | string
		"app.kubernetes.io/instance": metadata.name
		for k, v in commonLabels {
			(k): v
		}
	}
	metadata: annotations?: timoniv1.#Annotations
	if len(commonAnnotations) > 0 {
		metadata: annotations: {
			for k, v in commonAnnotations {
				(k): v
			}
		}
	}

	// Label selector for Deployment and Service.
	selector: timoniv1.#Selector & {
		#Name: metadata.name
		labels: "app.kubernetes.io/instance": metadata.name
	}

	// Component metadata for sub-resources.
	components: {
		auth:           timoniv1.#MetaComponent & {#Meta: metadata, #Component: "auth"}
		bootstrap:      timoniv1.#MetaComponent & {#Meta: metadata, #Component: "bootstrap"}
		routes:         timoniv1.#MetaComponent & {#Meta: metadata, #Component: "routes"}
		externalSecret: timoniv1.#MetaComponent & {#Meta: metadata, #Component: "externalsecret"}
		storage:        timoniv1.#MetaComponent & {#Meta: metadata, #Component: "storage"}
	}

	// =========================================================================
	// 1. GLOBAL & NAMING OVERRIDES
	// =========================================================================
	global:            *{} | {...}
	nameOverride:      *"" | string
	fullnameOverride:  *"" | string
	commonLabels:      *{} | timoniv1.#Labels
	commonAnnotations: *{} | timoniv1.#Annotations

	// =========================================================================
	// 2. WORKLOAD & IMAGE
	// =========================================================================
	replicaCount: *1 | int & ==1

	image!: timoniv1.#Image & {
		tag: strings.MinRunes(1) & != "latest" & != "stable" & != "main" & != "master" & != "dev"
	}

	imagePullSecrets: *[] | [...corev1.#LocalObjectReference]

	// =========================================================================
	// 3. AUTHENTICATION
	// =========================================================================
	auth: {
		secret:            *"" | string
		existingSecret:    *"" | string
		secretKey:         *"auth-secret" | #SecretKey
		allowRegistration: *false | bool

		if secret != "" {
			existingSecret: ""
		}
	}

	// =========================================================================
	// 4. SERVER & ENVIRONMENT
	// =========================================================================
	server: {
		port:            *1221 | int & >=1024 & <=65535
		publicUrl:       *"http://localhost:1221" | string & =~"^https?://[^ ]+$"
		trustedCaSecret: *"" | string
		trustedCaKey:    *"ca.crt" | string
	}

	extraEnv: *[] | [...corev1.#EnvVar]
	_validateExtraEnv: [
		for e in extraEnv {
			_notAuth:     !strings.HasPrefix(e.name, "AUTH_") & true
			_notTasks:    !strings.HasPrefix(e.name, "TASKS_") & true
			_notDb:       !strings.HasPrefix(e.name, "DATABASE_") & true
			_notStorage:  !strings.HasPrefix(e.name, "DOCUMENT_STORAGE_") & true
			_notReserved: !list.Contains(_reservedExactEnv, e.name) & true
		},
	]

	envFrom: *[] | [...corev1.#EnvFromSource]

	// =========================================================================
	// 5. BACKGROUND TASKS QUEUE
	// =========================================================================
	tasks: {
		workerEnabled:  *true | bool
		pollIntervalMs: *1000 | int & >=100 & <=60000
	}

	// =========================================================================
	// 6. DATABASE (Local SQLite vs. Remote libSQL)
	// =========================================================================
	database: {
		remoteUrl:        *"" | string & =~"^$|^(libsql|https)://[^ ]+$"
		authTokenSecret:  *"" | string
		authTokenKey:     *"auth-token" | #SecretKey
		encryptionSecret: *"" | string
		encryptionKey:    *"database-encryption-key" | #SecretKey

		if remoteUrl != "" {
			encryptionSecret: ""
			authTokenSecret:  != ""
		}
		if remoteUrl == "" {
			authTokenSecret: ""
		}
	}

	// =========================================================================
	// 7. DOCUMENT STORAGE (Filesystem vs. S3)
	// =========================================================================
	storage: {
		driver:           *"filesystem" | "s3"
		encryptionSecret: *"" | string
		encryptionKey:    *"document-encryption-keys" | #SecretKey
		s3: {
			forcePathStyle:     *true | bool
			endpoint:           *"" | string
			region:             *"" | string
			bucket:             *"" | string
			existingSecret:     *"" | string
			accessKeyIdKey:     *"access-key-id" | #SecretKey
			secretAccessKeyKey: *"secret-access-key" | #SecretKey
		}

		if driver == "s3" {
			s3: {
				endpoint:       != ""
				region:         != ""
				bucket:         != ""
				existingSecret: != ""
			}
		}
	}

	// =========================================================================
	// 8. SERVICE ACCOUNT
	// =========================================================================
	serviceAccount: {
		create:                       *true | bool
		name:                         *"" | string
		annotations:                  *{} | timoniv1.#Annotations
		automountServiceAccountToken: *false | bool
	}

	// =========================================================================
	// 9. SERVICE
	// =========================================================================
	service: {
		type:           *"ClusterIP" | "NodePort" | "LoadBalancer"
		port:           *1221 | int & >=1 & <=65535
		annotations:    *{} | timoniv1.#Annotations
		ipFamilyPolicy: *"" | "SingleStack" | "PreferDualStack" | "RequireDualStack"
		ipFamilies:     *[] | [...("IPv4" | "IPv6")] & list.MaxItems(2)
	}

	// =========================================================================
	// 10. GATEWAY API (HTTPRoute)
	// =========================================================================
	gatewayAPI: {
		enabled:    *false | bool
		httpRoutes: *[] | [...#HTTPRouteItem]
	}

	// =========================================================================
	// 11. EXTERNAL SECRETS OPERATOR
	// =========================================================================
	externalSecrets: {
		enabled:         *false | bool
		refreshInterval: *"1h" | string
		items:           *[] | [...#ExternalSecretItem]

		if enabled {
			_validateItems: [
				for item in items {
					_hits: [
						if item.spec.secretStoreRef != _|_ if item.spec.secretStoreRef.name != _|_ if item.spec.secretStoreRef.name != "" {
							true
						},
						if item.spec.data != _|_ for d in item.spec.data if d.sourceRef != _|_ if d.sourceRef.storeRef != _|_ if d.sourceRef.storeRef.name != _|_ if d.sourceRef.storeRef.name != "" {
							true
						},
						if item.spec.data != _|_ for d in item.spec.data if d.sourceRef != _|_ if d.sourceRef.generatorRef != _|_ if d.sourceRef.generatorRef.name != _|_ if d.sourceRef.generatorRef.name != "" {
							true
						},
						if item.spec.dataFrom != _|_ for df in item.spec.dataFrom if df.sourceRef != _|_ if df.sourceRef.storeRef != _|_ if df.sourceRef.storeRef.name != _|_ if df.sourceRef.storeRef.name != "" {
							true
						},
						if item.spec.dataFrom != _|_ for df in item.spec.dataFrom if df.sourceRef != _|_ if df.sourceRef.generatorRef != _|_ if df.sourceRef.generatorRef.name != _|_ if df.sourceRef.generatorRef.name != "" {
							true
						},
					]
					_hasStoreRef: (len(_hits) > 0) & true
				},
			]
		}
	}

	// =========================================================================
	// 12. PROBES & RESOURCES
	// =========================================================================
	probes: {
		startup: #ProbeConfig & {
			enabled:          *true | bool
			path:             *"/api/health" | string
			failureThreshold: *60 | int
			periodSeconds:    *5 | int
			timeoutSeconds:   *5 | int
		}
		readiness: #ProbeConfig & {
			enabled:          *true | bool
			path:             *"/api/health" | string
			failureThreshold: *3 | int
			periodSeconds:    *10 | int
			timeoutSeconds:   *5 | int
		}
		liveness: #ProbeConfig & {
			enabled:          *true | bool
			path:             *"/api/ping" | string
			failureThreshold: *3 | int
			periodSeconds:    *20 | int
			timeoutSeconds:   *5 | int
		}
	}

	resources: timoniv1.#ResourceRequirements & {
		requests: {
			cpu:    *"250m" | timoniv1.#CPUQuantity
			memory: *"512Mi" | timoniv1.#MemoryQuantity
		}
		limits: {
			cpu:    *"1000m" | timoniv1.#CPUQuantity
			memory: *"1Gi" | timoniv1.#MemoryQuantity
		}
	}

	// =========================================================================
	// 15. POD SECURITY CONTEXT & SCHEDULING
	// =========================================================================
	podSecurityContext: corev1.#PodSecurityContext & {
		runAsNonRoot:        *true | bool
		runAsUser:           *1000 | int
		runAsGroup:          *1000 | int
		fsGroup:             *1000 | int
		fsGroupChangePolicy: *"OnRootMismatch" | string
		seccompProfile: type: *"RuntimeDefault" | string
	}

	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		readOnlyRootFilesystem:   *true | bool
		capabilities: drop: *["ALL"] | [...string]
	}

	podLabels: *{} | timoniv1.#Labels
	_validatePodLabels: {
		for k, _ in podLabels {
			_notName:     (k != "app.kubernetes.io/name") & true
			_notInstance: (k != "app.kubernetes.io/instance") & true
		}
	}

	podAnnotations:                *{} | timoniv1.#Annotations
	nodeSelector:                  *{} | {[string]: string}
	tolerations:                   *[] | [...corev1.#Toleration]
	affinity:                      *{} | corev1.#Affinity
	topologySpreadConstraints:     *[] | [...corev1.#TopologySpreadConstraint]
	priorityClassName:             *"" | string
	terminationGracePeriodSeconds: *30 | int

	// =========================================================================
	// 16. PERSISTENCE
	// =========================================================================
	persistence: {
		enabled:       *true | bool
		existingClaim: *"" | string
		storageClass:  *"" | string
		size:          *"5Gi" | string & =~"^[1-9][0-9]*(Mi|Gi|Ti)$"
		accessModes:   *["ReadWriteOnce"] | [("ReadWriteOnce" | "ReadWriteOncePod" | "ReadWriteMany")]
		retain:        *true | bool
		annotations:   *{} | timoniv1.#Annotations
	}

	// =========================================================================
	// 17. PROTECTED FIRST-ADMIN BOOTSTRAP
	// =========================================================================
	bootstrap: {
		enabled:        *true | bool
		email:          *"admin@example.test" | string & strings.MinRunes(3)
		name:           *"Administrator" | string
		password:       *"" | string
		existingSecret: *"" | string
		passwordKey:    *"password" | #SecretKey

		if password != "" {
			existingSecret: ""
		}
	}

	// =========================================================================
	// 18. RUNTIME EPHEMERAL VOLUMES
	// =========================================================================
	runtime: {
		temporarySize: *"1Gi" | string
		homeSize:      *"256Mi" | string
	}

	// =========================================================================
	// COMPUTED HELPERS (mirroring Helm _helpers.tpl)
	// =========================================================================
	_rawFullname: [
		if fullnameOverride != "" { fullnameOverride },
		if nameOverride != "" { "\(metadata.name)-\(nameOverride)" },
		metadata.name,
	][0]
	#fullname: (#TruncateName & {#in: _rawFullname, #max: 63}).out

	#serviceAccountName: [
		if serviceAccount.name != "" { serviceAccount.name },
		if serviceAccount.create { #fullname },
		"default",
	][0]

	#authSecretName: [
		if auth.existingSecret != "" { auth.existingSecret },
		"\((#TruncateName & {#in: #fullname, #max: 58}).out)-auth",
	][0]

	#bootstrapConfigMapName: "\((#TruncateName & {#in: #fullname, #max: 44}).out)-bootstrap"

	#bootstrapSecretName: [
		if bootstrap.existingSecret != "" { bootstrap.existingSecret },
		"\((#TruncateName & {#in: #fullname, #max: 53}).out)-bootstrap",
	][0]

	#claimName: [
		if persistence.existingClaim != "" { persistence.existingClaim },
		#fullname,
	][0]

	#nativeEnv: list.Concat([
		[
			{name: "PORT", value: "\(server.port)"},
			{name: "APP_BASE_URL", value: server.publicUrl},
			{name: "SERVER_HOSTNAME", value: "0.0.0.0"},
			{
				name: "DATABASE_URL"
				value: [
					if database.remoteUrl != "" { database.remoteUrl },
					"file:/app/app-data/db/db.sqlite",
				][0]
			},
			if database.authTokenSecret != "" {
				name: "DATABASE_AUTH_TOKEN"
				valueFrom: secretKeyRef: {
					name: database.authTokenSecret
					key:  database.authTokenKey
				}
			},
			if database.encryptionSecret != "" {
				name: "DATABASE_ENCRYPTION_KEY"
				valueFrom: secretKeyRef: {
					name: database.encryptionSecret
					key:  database.encryptionKey
				}
			},
			if storage.encryptionSecret != "" {
				name: "DOCUMENT_STORAGE_DOCUMENT_KEY_ENCRYPTION_KEYS"
				valueFrom: secretKeyRef: {
					name: storage.encryptionSecret
					key:  storage.encryptionKey
				}
			},
			{name: "DOCUMENT_STORAGE_DRIVER", value: storage.driver},
			{
				name: "DOCUMENT_STORAGE_ENCRYPTION_IS_ENABLED"
				value: [
					if storage.encryptionSecret != "" { "true" },
					"false",
				][0]
			},
			if storage.driver == "s3" {
				name:  "DOCUMENT_STORAGE_S3_FORCE_PATH_STYLE"
				value: "\(storage.s3.forcePathStyle)"
			},
			if storage.driver == "s3" {
				name:  "DOCUMENT_STORAGE_S3_ENDPOINT"
				value: storage.s3.endpoint
			},
			if storage.driver == "s3" {
				name:  "DOCUMENT_STORAGE_S3_REGION"
				value: storage.s3.region
			},
			if storage.driver == "s3" {
				name:  "DOCUMENT_STORAGE_S3_BUCKET_NAME"
				value: storage.s3.bucket
			},
			if storage.driver == "s3" {
				name: "DOCUMENT_STORAGE_S3_ACCESS_KEY_ID"
				valueFrom: secretKeyRef: {
					name: storage.s3.existingSecret
					key:  storage.s3.accessKeyIdKey
				}
			},
			if storage.driver == "s3" {
				name: "DOCUMENT_STORAGE_S3_SECRET_ACCESS_KEY"
				valueFrom: secretKeyRef: {
					name: storage.s3.existingSecret
					key:  storage.s3.secretAccessKeyKey
				}
			},
			{name: "DOCUMENT_STORAGE_FILESYSTEM_ROOT", value: "/app/app-data/documents"},
			{name: "PAPRA_CONFIG_DIR", value: "/app/app-data"},
			{name: "TASKS_PERSISTENCE_DRIVER", value: "libsql"},
			{name: "TASKS_PERSISTENCE_DRIVERS_LIBSQL_URL", value: "file:/app/app-data/db/tasks.sqlite"},
			{name: "TASKS_PERSISTENCE_DRIVERS_LIBSQL_MIGRATE_WITH_PRAGMA", value: "true"},
			{name: "TASKS_PERSISTENCE_DRIVERS_LIBSQL_POLL_INTERVAL_MS", value: "\(tasks.pollIntervalMs)"},
			{
				name: "PROCESS_MODE"
				value: [
					if tasks.workerEnabled { "all" },
					"web",
				][0]
			},
			{name: "AUTH_FIRST_USER_AS_ADMIN", value: "false"},
			{name: "AUTH_IS_REGISTRATION_ENABLED", value: "\(auth.allowRegistration)"},
			{name: "AUTH_PROVIDERS_EMAIL_IS_ENABLED", value: "true"},
			{name: "AUTH_IS_EMAIL_VERIFICATION_REQUIRED", value: "false"},
			{name: "AUTH_IS_PASSWORD_RESET_ENABLED", value: "false"},
			{name: "BETTER_AUTH_TELEMETRY", value: "0"},
			{name: "HOME", value: "/home/nonroot"},
			{name: "XDG_CACHE_HOME", value: "/tmp/cache"},
			if server.trustedCaSecret != "" {
				name:  "NODE_EXTRA_CA_CERTS"
				value: "/trusted-ca/ca.crt"
			},
			{
				name: "AUTH_SECRET"
				valueFrom: secretKeyRef: {
					name: #authSecretName
					key:  auth.secretKey
				}
			},
		],
		extraEnv,
	])

	#mounts: [
		{name: "workspace", mountPath: "/app/app-data"},
		{name: "tmp", mountPath: "/tmp"},
		{name: "home", mountPath: "/home/nonroot"},
		if server.trustedCaSecret != "" {
			{name: "trusted-ca", mountPath: "/trusted-ca", readOnly: true}
		},
	]
}

// Gateway API HTTPRoute auxiliary schemas.
#HTTPRouteParentRef: {
	group?:       string
	kind?:        string
	name!:        string & strings.MinRunes(1)
	namespace?:   string
	sectionName?: string
	port?:        int & >=1 & <=65535
}

#HTTPRoutePathMatch: {
	type?:  "Exact" | "PathPrefix" | "RegularExpression"
	value?: string
}

#HTTPRouteMatch: {
	path?:        #HTTPRoutePathMatch
	headers?:     [...{...}]
	queryParams?: [...{...}]
	method?:      string
}

#HTTPRouteBackendRef: {
	name!:      string & strings.MinRunes(1)
	namespace?: string
	group?:     string
	kind?:      string
	port?:      int & >=1 & <=65535
	weight?:    int & >=0
	filters?:   [...{...}]
}

#HTTPRouteRule: {
	matches:            *[] | [...#HTTPRouteMatch]
	filters:            *[] | [...{...}]
	backendRefs:        *[] | [...#HTTPRouteBackendRef]
	omitDefaultBackend: *false | bool
}

#HTTPRouteItem: {
	name:        *"" | string
	labels:      *{} | timoniv1.#Labels
	annotations: *{} | timoniv1.#Annotations
	parentRefs!: [...#HTTPRouteParentRef] & [_, ...]
	hostnames:   *[] | [...string]
	rules:       *[] | [...#HTTPRouteRule]
}

// ExternalSecret item schema.
#ExternalSecretItem: {
	name:             *"" | string
	fullnameOverride: *"" | string
	labels:           *{} | timoniv1.#Labels
	annotations:      *{} | timoniv1.#Annotations
	spec!: {
		refreshInterval?: string
		secretStoreRef?: {
			name!: string
			kind?: *"ClusterSecretStore" | "SecretStore"
		}
		target?: {
			name?:           string
			creationPolicy?: string
			deletionPolicy?: string
			[string]:        _
		}
		data?:     [...]
		dataFrom?: [...]
		[string]:  _
	}
}

// Reusable HTTP probe configuration schema.
#ProbeConfig: {
	enabled:              *true | bool
	path:                 string & =~"^/"
	failureThreshold:     int & >=1
	periodSeconds:        int & >=1
	timeoutSeconds:       int & >=1
	requireBootComplete?: bool
}

// Helper to truncate Kubernetes resource names and strip trailing hyphens.
#TruncateName: {
	#in:  string
	#max: int
	_runes: strings.Runes(#in)
	_cut: [
		if len(_runes) > #max { strings.SliceRunes(#in, 0, #max) },
		#in,
	][0]
	out: strings.TrimSuffix(_cut, "-")
}

// Validated key name for Kubernetes Secret keys.
#SecretKey: string & strings.MinRunes(1) & =~"^[A-Za-z0-9._-]+$"

// Managed environment variable names that extraEnv must not override.
_reservedExactEnv: [
	"PROCESS_MODE",
	"PORT",
	"SERVER_HOSTNAME",
	"APP_BASE_URL",
	"SERVER_BASE_URL",
	"CLIENT_BASE_URL",
	"PAPRA_CONFIG_DIR",
	"HOME",
]

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	// Enforce unique HTTPRoute names when Gateway API is enabled.
	if config.gatewayAPI.enabled {
		_uniqueRouteNames: {
			for i, r in config.gatewayAPI.httpRoutes {
				let _route = #HTTPRoute & {#config: config, #route: r, #index: i}
				(_route.metadata.name): i
			}
		}
	}

	objects: {
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}
		if config.auth.existingSecret == "" {
			authSecret: #AuthSecret & {#config: config}
		}
		if config.bootstrap.enabled && config.bootstrap.existingSecret == "" {
			bootstrapSecret: #BootstrapSecret & {#config: config}
		}
		if config.bootstrap.enabled {
			bootstrapCM: #BootstrapConfigMap & {#config: config}
		}
		if config.persistence.enabled && config.persistence.existingClaim == "" {
			storagePVC: #StoragePVC & {#config: config}
		}
		if config.externalSecrets.enabled {
			for i, item in config.externalSecrets.items {
				"externalsecret_\(i)": #ExternalSecret & {#config: config, #item: item}
			}
		}

		svc: #Service & {#config: config}
		deploy: #Deployment & {
			#config: config
			if config.bootstrap.enabled {
				#bootstrapCMName: objects.bootstrapCM.metadata.name
			}
		}

		if config.gatewayAPI.enabled {
			for i, r in config.gatewayAPI.httpRoutes {
				"httproute_\(i)": #HTTPRoute & {#config: config, #route: r, #index: i}
			}
		}
	}
}
