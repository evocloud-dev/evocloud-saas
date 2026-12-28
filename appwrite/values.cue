// Reference: https://github.com/helmforgedev/charts/blob/main/charts/appwrite/values.yaml
// Appwrite Timoni Module Values
// =============================================================================
// Self-hosted backend-as-a-service platform.
// Requires MariaDB and Redis. This module deploys the Appwrite API,
// console, realtime, workers, schedulers, maintenance, MariaDB, and Redis services.
//
// Note: openruntimes-executor, assistant, and browser services are not included
// in this release. Functions execution requires a separate executor setup.
// =============================================================================

@if(!debug)

package main

values: {
	// Override the chart name used in resource names
	nameOverride: ""

	// Override the full release name used in resource names
	fullnameOverride: ""

	// Labels added to every resource created by this module
	commonLabels: {}
	// Annotations added to every module-owned resource.
	commonAnnotations: {}

	// =========================================================================
	// Images
	// =========================================================================

	image: {
		// Appwrite server image repository
		repository: "docker.io/appwrite/appwrite"
		// Appwrite image tag. Defaults to appVersion.
		tag: "2.8.2"
		// Image pull policy
		pullPolicy: "IfNotPresent"
	}

	console: {
		// HTTP port listened on by the Appwrite Console process
		containerPort: 3000
		// Cluster-facing Console Service port
		servicePort: 80
		image: {
			// Appwrite console image repository
			repository: "docker.io/appwrite/new"
			// Console image tag
			tag: "1.2.533-self-hosted"
			// Console image pull policy
			pullPolicy: "IfNotPresent"
		}
		// Resources for Console pods
		resources: {
			requests: {
				cpu:    "50m"
				memory: "128Mi"
			}
			limits: {
				cpu:    "500m"
				memory: "512Mi"
			}
		}
	}

	// Image pull secrets for private registries
	imagePullSecrets: []

	// =========================================================================
	// Appwrite Configuration
	// =========================================================================

	appwrite: {
		// Appwrite project locale (ISO 639-1)
		locale: "en"
		// Domain used for API and console. Auto-detected from ingress when empty.
		domain: ""
		// Encryption key for Appwrite (64-char hex). Auto-generated if empty.
		openSslKeyV1: ""
		// Existing secret containing Appwrite secrets
		existingSecret: ""
		// Secret key for the OpenSSL encryption key in appwrite.existingSecret
		existingSecretOpenSslKey: "appwrite-openssl-key"
		// Secret key for the internal JWT secret in appwrite.existingSecret
		existingSecretJwtKey: "appwrite-jwt-secret"
		// Error reporting and container log formatting
		logging: {
			// Deprecated compatibility field; empty, default or sentry only. No provider env is emitted.
			provider: ""
			// Container log format: pretty or json
			format: "pretty"
			// Sentry DSN for error tracking
			sentryDsn: ""
		}
		// SMTP configuration for outgoing emails
		smtp: {
			host:     ""
			port:     ""
			secure:   ""
			username: ""
			password: ""
			// Existing secret containing SMTP password
			existingSecret: ""
			// Secret key for SMTP password
			existingSecretPasswordKey: "smtp-password"
		}
		// Usage statistics collection. Appwrite 2.0 requires an external ClickHouse
		// DSN via _APP_CONNECTIONS_DB_USAGE before enabling this setting.
		usageStats: "disabled"
		// GraphQL API
		graphql: "enabled"
		// Functions settings
		functions: {
			// Max function timeout in seconds
			timeout: 900
			// Allowed runtimes (comma-separated list or empty for all)
			runtimes: ""
		}
		// Storage settings
		storage: {
			// Max file upload size in bytes (default 30MB)
			limit: 30000000
			// Antivirus scanning
			antivirus: "disabled"
		}
		// Additional environment variables applied to all Appwrite pods
		extraEnv: []
	}

	// =========================================================================
	// Services
	// =========================================================================

	api: {
		// Number of API server replicas
		replicaCount: 1
		// HTTP port listened on by the Appwrite API process
		containerPort: 80
		// Resources for API pods
		resources: {
			requests: {
				cpu:    "100m"
				memory: "256Mi"
			}
			limits: {
				cpu:    "1000m"
				memory: "1Gi"
			}
		}
		// Node selector for API pods
		nodeSelector: {}
		// Tolerations for API pods
		tolerations: []
		// Pod annotations for API pods
		podAnnotations: {}
	}

	realtime: {
		// Number of realtime server replicas
		replicaCount: 1
		// WebSocket port listened on by the Appwrite realtime process
		containerPort: 80
		// Cluster-facing realtime Service port
		servicePort: 80
		// Resources for realtime pods
		resources: {
			requests: {
				cpu:    "100m"
				memory: "256Mi"
			}
			limits: {
				cpu:    "500m"
				memory: "512Mi"
			}
		}
		// Node selector for realtime pods
		nodeSelector: {}
		// Tolerations for realtime pods
		tolerations: []
		// Pod annotations for realtime pods
		podAnnotations: {}
	}

	// =========================================================================
	// Workers
	// =========================================================================

	workers: {
		// Global resources for all worker pods (overridden per-worker if set)
		resources: {
			requests: {
				cpu:    "50m"
				memory: "128Mi"
			}
			limits: {
				cpu:    "500m"
				memory: "512Mi"
			}
		}
		// Individual worker toggles and overrides
		// Removed upstream in 2.0; retained only to reject stale enabled settings.
		audits: {
			enabled: false
		}
		jobs: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		screenshots: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		// Removed upstream in 2.8.x (worker-executions binary no longer exists in appwrite:2.8.2).
		executions: {
			enabled:      false
			replicaCount: 1
			resources:    {}
		}
		notifications: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		webhooks: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		deletes: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		databases: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		builds: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		certificates: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		functions: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		// Removed upstream in 2.8.x (worker-mails binary no longer exists in appwrite:2.8.2).
		mails: {
			enabled:      false
			replicaCount: 1
			resources:    {}
		}
		messaging: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		migrations: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		statsResources: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
		statsUsage: {
			enabled:      true
			replicaCount: 1
			resources:    {}
		}
	}

	// =========================================================================
	// Schedulers and Maintenance
	// =========================================================================

	schedulers: {
		functions: {
			enabled: true
			resources: {
				requests: {
					cpu:    "50m"
					memory: "128Mi"
				}
				limits: {
					cpu:    "250m"
					memory: "256Mi"
				}
			}
		}
		messages: {
			enabled: true
			resources: {
				requests: {
					cpu:    "50m"
					memory: "128Mi"
				}
				limits: {
					cpu:    "250m"
					memory: "256Mi"
				}
			}
		}
		executions: {
			enabled: false
			resources: {
				requests: {
					cpu:    "50m"
					memory: "128Mi"
				}
				limits: {
					cpu:    "250m"
					memory: "256Mi"
				}
			}
		}
	}

	maintenance: {
		// Enable the maintenance task pod
		enabled: true
		resources: {
			requests: {
				cpu:    "50m"
				memory: "128Mi"
			}
			limits: {
				cpu:    "250m"
				memory: "256Mi"
			}
		}
	}

	tasks: {
		statsResources: {
			// Deploy the statistics scheduler only when appwrite.usageStats is enabled.
			enabled: true
			resources: {
				requests: {
					cpu:    "50m"
					memory: "128Mi"
				}
				limits: {
					cpu:    "250m"
					memory: "256Mi"
				}
			}
		}
	}

	// =========================================================================
	// Database
	// =========================================================================

	database: {
		// Database adapter Appwrite uses (`_APP_DB_ADAPTER`). This module provisions
		// MariaDB, so keep "mariadb". The upstream 2.0 installer PostgreSQL default
		// does not migrate existing MariaDB data.
		adapter: "mariadb"
		// Database mode: auto | external
		mode: "auto"
		external: {
			// External MariaDB hostname
			host: ""
			// External MariaDB port
			port: 3306
			// External MariaDB root user (needed by Appwrite for schema migrations)
			rootUser: "root"
			// External MariaDB root password. Ignored when existingSecret is set.
			rootPassword: ""
			// Database name
			name: "appwrite"
			// Existing secret with external database root password
			existingSecret: ""
			// Secret key for external database root password
			existingSecretPasswordKey: "mariadb-root-password"
		}
	}

	// Deploy MariaDB
	mariadb: {
		enabled:      true
		architecture: "standalone"
		image: {
			// MariaDB image repository
			repository: "docker.io/library/mariadb"
			// MariaDB image tag
			tag: "13.1.2"
			// MariaDB image pull policy
			pullPolicy: "IfNotPresent"
		}
		auth: {
			database:     "appwrite"
			username:     "appwrite"
			password:     "Mariadb_password"
			rootPassword: ""
		}
		// Pod security context for MariaDB pods
		podSecurityContext: {
			fsGroup:             999
			fsGroupChangePolicy: "OnRootMismatch"
			seccompProfile: {
				type: "RuntimeDefault"
			}
		}
		// Container security context for MariaDB pods
		securityContext: {
			allowPrivilegeEscalation: false
			readOnlyRootFilesystem:   false
			runAsNonRoot:             true
			runAsUser:                999
			runAsGroup:               999
			capabilities: {
				drop: ["ALL"]
			}
		}
		standalone: {
			persistence: {
				enabled: true
				size:    "8Gi"
			}
			// Resources for MariaDB pods
			resources: {
				requests: {
					cpu:    "250m"
					memory: "512Mi"
				}
				limits: {
					cpu:    "500m"
					memory: "1Gi"
				}
			}
		}
		config: {
			myCnf: """
				[mariadbd]
				innodb_flush_method = fsync
				"""
		}
	}

	// =========================================================================
	// Cache (Redis)
	// =========================================================================

	cache: {
		// Cache mode: auto | external
		mode: "auto"
		external: {
			// External Redis hostname
			host: ""
			// External Redis port
			port: 6379
			// External Redis password. Ignored when existingSecret is set.
			password: ""
			// Existing secret with external Redis password
			existingSecret: ""
			// Secret key for external Redis password
			existingSecretPasswordKey: "redis-password"
		}
	}

	// Deploy Redis
	redis: {
		enabled:      true
		architecture: "standalone"
		image: {
			// Redis image repository
			repository: "docker.io/valkey/valkey"
			// Redis image tag
			tag: "9.2"
			// Redis image pull policy
			pullPolicy: "IfNotPresent"
		}
		auth: {
			enabled:  true
			password: ""
		}
		// Pod security context for Redis pods
		podSecurityContext: {
			fsGroup: 999
			seccompProfile: {
				type: "RuntimeDefault"
			}
		}
		// Container security context for Redis pods
		securityContext: {
			allowPrivilegeEscalation: false
			readOnlyRootFilesystem:   false
			runAsNonRoot:             true
			runAsUser:                999
			runAsGroup:               999
			capabilities: {
				drop: ["ALL"]
			}
		}
		standalone: {
			persistence: {
				enabled: true
				size:    "2Gi"
			}
			args: ["--maxmemory", "512mb", "--maxmemory-policy", "allkeys-lru"]
			// Resources for Redis pods
			resources: {
				requests: {
					cpu:    "100m"
					memory: "128Mi"
				}
				limits: {
					cpu:    "500m"
					memory: "512Mi"
				}
			}
		}
	}

	// =========================================================================
	// Persistence (Shared Volumes)
	// =========================================================================

	persistence: {
		// Enable shared PVCs for Appwrite data
		enabled: true
		// Storage class for shared PVCs. Must support ReadWriteMany when replicaCount > 1.
		storageClass: ""
		// Access modes for shared PVCs
		accessModes: ["ReadWriteOnce"]
		uploads: {
			// PVC size for file uploads
			size: "10Gi"
		}
		cache: {
			// PVC size for cache
			size: "2Gi"
		}
		certificates: {
			// PVC size for SSL certificates
			size: "1Gi"
		}
		functions: {
			// PVC size for function code
			size: "5Gi"
		}
		builds: {
			// PVC size for function builds
			size: "5Gi"
		}
		sites: {
			// PVC size for sites/hosting
			size: "5Gi"
		}
	}

	// =========================================================================
	// Service
	// =========================================================================

	service: {
		// Service type for Appwrite API
		type: "ClusterIP"
		// Appwrite API port
		port: 80
		// Annotations for the API service
		annotations: {}
		// Set the ipFamilyPolicy for dual-stack (GR-058)
		ipFamilyPolicy: ""
		// Set the ipFamilies for dual-stack
		ipFamilies: []
	}

	// =========================================================================
	// Service Account
	// =========================================================================

	serviceAccount: {
		// Create a ServiceAccount
		create:      true
		name:        ""
		annotations: {}
		// Mount the Kubernetes API token into Appwrite application pods (backup Pods always disable it)
		automountServiceAccountToken: false
	}

	// =========================================================================
	// Security
	// =========================================================================

	podSecurityContext: {
		seccompProfile: {
			type: "RuntimeDefault"
		}
	}

	securityContext: {
		allowPrivilegeEscalation: false
		readOnlyRootFilesystem:   false
		capabilities: {
			drop: ["ALL"]
		}
	}

	// =========================================================================
	// Probes
	// =========================================================================

	livenessProbe: {
		enabled:             true
		initialDelaySeconds: 30
		periodSeconds:       20
		timeoutSeconds:      5
		failureThreshold:    6
	}

	readinessProbe: {
		enabled:             true
		initialDelaySeconds: 15
		periodSeconds:       10
		timeoutSeconds:      5
		failureThreshold:    6
	}

	startupProbe: {
		enabled:             true
		initialDelaySeconds: 10
		periodSeconds:       10
		timeoutSeconds:      5
		failureThreshold:    30
	}

	// =========================================================================
	// Backup (MariaDB via mysqldump to S3)
	// =========================================================================

	backup: {
		// Enable scheduled MariaDB backup to S3-compatible storage
		enabled: false
		// Cron schedule for the backup job
		schedule: "0 3 * * *"
		// Suspend the CronJob (useful for CI or temporary disable)
		suspend: false
		// CronJob concurrency policy
		concurrencyPolicy: "Forbid"
		// Number of successful job runs to keep
		successfulJobsHistoryLimit: 3
		// Number of failed job runs to keep
		failedJobsHistoryLimit: 3
		// Number of retries before marking the job as failed
		backoffLimit: 1
		// Prefix for the backup archive filename
		archivePrefix: "appwrite"
		images: {
			// MariaDB client image for mysqldump
			mariadb: "docker.io/library/mariadb:11.8.9-noble"
			// MinIO client image for S3 upload
			uploader: "docker.io/helmforge/mc:1.0.0"
		}
		// Resources for backup containers
		resources: {}
		serviceAccount: {
			// Create a dedicated ServiceAccount for backup jobs
			create: true
			// Existing dedicated ServiceAccount name when create is false
			name: ""
			// Annotations for IRSA or another workload identity integration
			annotations: {}
			// Mount the Kubernetes API token into backup pods
			automountServiceAccountToken: false
		}
		// Pod security context for backup jobs
		podSecurityContext: {
			runAsNonRoot: true
			runAsUser:    1000
			runAsGroup:   1000
			fsGroup:      1000
			seccompProfile: {
				type: "RuntimeDefault"
			}
		}
		// Container security context for backup jobs
		securityContext: {
			allowPrivilegeEscalation: false
			readOnlyRootFilesystem:   true
			capabilities: {
				drop: ["ALL"]
			}
		}
		database: {
			// Extra arguments passed to mysqldump without shell evaluation
			mysqldumpArgs: ["--single-transaction", "--routines", "--triggers"]
		}
		s3: {
			// S3-compatible endpoint URL (required when backup.enabled is true)
			endpoint: ""
			// AWS region used by workload identity and regional bucket creation
			region: ""
			// S3 bucket name (required when backup.enabled is true)
			bucket: ""
			// S3 key prefix inside the bucket
			prefix: "appwrite"
			// Create the bucket if it does not exist
			createBucketIfNotExists: true
			// Existing secret with S3 credentials (overrides accessKey/secretKey)
			existingSecret: ""
			// Key in existing secret for access key
			existingSecretAccessKeyKey: "access-key"
			// Key in existing secret for secret key
			existingSecretSecretKeyKey: "secret-key"
			// S3 access key (ignored when existingSecret is set)
			accessKey: ""
			// S3 secret key (ignored when existingSecret is set)
			secretKey: ""
			// Use EKS Pod Identity or IRSA instead of static S3 credentials
			credentialsFromPodIdentity: false
		}
	}

	// =========================================================================
	// Scheduling
	// =========================================================================

	nodeSelector:                  {}
	tolerations:                   []
	topologySpreadConstraints:     []
	priorityClassName:             ""
	terminationGracePeriodSeconds: 60

	// =========================================================================
	// Extra
	// =========================================================================

	extraEnv:          []
	extraVolumes:      []
	extraVolumeMounts: []

	// Gateway API configuration (GR-060)
	gateway: {
		enabled:     true
		annotations: {}
		hostnames:   ["appwrite.example.com"]
		parentRefs: [
			{
				name:      "shared-gtw"
				namespace: "evocloud-ns"
			},
		]
		rules: [
			{
				matches: [
					{
						path: {
							type:  "PathPrefix"
							value: "/v1/realtime"
						}
					},
				]
				backendRefs: [
					{
						name: "realtime"
						port: 80
					},
				]
			},
			{
				matches: [
					{
						path: {
							type:  "PathPrefix"
							value: "/v1"
						}
					},
				]
				backendRefs: [
					{
						name: "api"
						port: 80
					},
				]
			},
			{
				matches: [
					{
						path: {
							type:  "PathPrefix"
							value: "/"
						}
					},
				]
				backendRefs: [
					{
						name: "console"
						port: 80
					},
				]
			},
		]
	}

	// ExternalSecrets configuration (GR-061)
	externalSecrets: {
		enabled:         false
		apiVersion:      "external-secrets.io/v1"
		refreshInterval: "0"
		secretStoreRef: {
			name: ""
			kind: "ClusterSecretStore"
		}
		target: {
			creationPolicy: "Owner"
		}
		data: []
	}
}
