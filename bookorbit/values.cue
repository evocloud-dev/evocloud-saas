// Reference: https://github.com/bookorbit/bookorbit/blob/main/docker-compose.yml
// BookOrbit Timoni Module Values
// =============================================================================
// Self-hosted library management and reading platform for ebooks, PDFs,
// audiobooks, and comics with Kobo device sync, optional Kokoro TTS, and
// optional Read-Aloud audio alignment.
// =============================================================================

package main

values: {
	// =========================================================================
	// BookOrbit Application
	// =========================================================================

	app: {
		// Deploy BookOrbit application Deployment and Service
		enabled: true
		// Number of BookOrbit app replicas (keep 1 unless /data PVC is ReadWriteMany)
		replicaCount: 1
		image: {
			// BookOrbit app image repository
			repository: "ghcr.io/bookorbit/bookorbit"
			// BookOrbit app image tag
			tag: "latest"
			// Image pull policy
			pullPolicy: "IfNotPresent"
		}
		service: {
			// Kubernetes Service type
			type: "ClusterIP"
			// Cluster-facing Service port
			port: 3000
			// HTTP port listened on by the BookOrbit container
			targetPort: 3000
		}
		// CPU and memory requests and limits for BookOrbit app pods
		resources: {
			limits: {
				memory: "2Gi"
				cpu:    "1000m"
			}
			requests: {
				memory: "512Mi"
				cpu:    "100m"
			}
		}
		// Health probe configuration (/api/v1/health)
		healthCheck: {
			enabled:             true
			path:                "/api/v1/health"
			initialDelaySeconds: 20
			periodSeconds:       30
			timeoutSeconds:      5
			failureThreshold:    3
		}
		// Optional PodDisruptionBudget for BookOrbit app
		podDisruptionBudget: {
			enabled:      false
			minAvailable: 1
		}
	}

	// =========================================================================
	// Database (PostgreSQL / pgvector)
	// =========================================================================

	database: {
		// Database mode: auto | external
		// In "auto" mode, set postgresql.enabled=true for bundled Postgres or
		// set postgresql.enabled=false and configure database.external below.
		mode: "auto"
		external: {
			// External PostgreSQL hostname
			host: ""
			// External PostgreSQL port
			port: 5432
			// External PostgreSQL username
			user: "bookorbit"
			// External PostgreSQL password. Ignored when existingSecret is set.
			password: ""
			// External PostgreSQL database name (must have uuid-ossp, pg_trgm, and vector extensions)
			database: "bookorbit"
			// Optional full connection URI (overrides host/port/user/password/database)
			url: ""
			// Existing Secret containing the external database password
			existingSecret: ""
			// Key in existingSecret holding the external database password
			existingSecretPasswordKey: "POSTGRES_PASSWORD"
		}
	}

	// Bundled standalone PostgreSQL (pgvector) StatefulSet
	postgresql: {
		// Deploy bundled PostgreSQL StatefulSet. Set false when using database.mode: "external".
		enabled: true
		auth: {
			// Existing Secret containing POSTGRES_PASSWORD (skips generating <name>-postgresql Secret)
			existingSecret: ""
			// PostgreSQL application username
			username: "bookorbit"
			// PostgreSQL password. Replace before production use.
			password: "change-this-password"
			// PostgreSQL database name
			database: "bookorbit"
		}
		primary: {
			image: {
				// PostgreSQL image repository (pgvector required by BookOrbit)
				repository: "pgvector/pgvector"
				// PostgreSQL image tag (check docs/POSTGRES_COLLATION.md before changing Debian release)
				tag: "pg18-trixie"
				// PostgreSQL image pull policy
				pullPolicy: "IfNotPresent"
			}
			persistence: {
				// Enable persistent storage via StatefulSet volumeClaimTemplates
				enabled: true
				// Persistent Volume size for PostgreSQL data
				size: "10Gi"
				// Access modes for PostgreSQL PVC
				accessModes: ["ReadWriteOnce"]
				// StorageClass name (empty uses cluster default)
				storageClassName: ""
			}
			// CPU and memory requests and limits for PostgreSQL pods
			resources: {
				limits: {
					memory: "1Gi"
					cpu:    "1000m"
				}
				requests: {
					memory: "256Mi"
					cpu:    "100m"
				}
			}
		}
		// pg_isready probe configuration
		healthCheck: {
			enabled:             true
			initialDelaySeconds: 20
			periodSeconds:       10
			timeoutSeconds:      5
			failureThreshold:    10
		}
	}

	// =========================================================================
	// Optional Microservices (Kokoro TTS & Read-Aloud Worker)
	// =========================================================================

	// Opt-in TTS service (corresponds to compose profile "tts").
	// BookOrbit reaches it inside the cluster at
	// http://<name>-kokoro.<namespace>.svc.cluster.local:8880/v1,
	// so no external port is exposed by default.
	kokoro: {
		// Enable Kokoro TTS Deployment and Service
		enabled: true
		// Number of Kokoro replicas
		replicaCount: 1
		image: {
			// Kokoro image repository
			repository: "ghcr.io/remsky/kokoro-fastapi-cpu"
			// Kokoro image tag
			tag: "v0.10.0"
			// Kokoro image pull policy
			pullPolicy: "IfNotPresent"
		}
		service: {
			// Kubernetes Service type
			type: "ClusterIP"
			// Kokoro Service port (reachable in-cluster at http://<name>-kokoro.<ns>.svc.cluster.local:8880/v1)
			port: 8880
		}
		// CPU and memory requests and limits for Kokoro pods
		resources: {
			limits: {
				memory: "4Gi"
				cpu:    "2000m"
			}
			requests: {
				memory: "1Gi"
				cpu:    "500m"
			}
		}
		// Health probe configuration (/v1/audio/voices)
		healthCheck: {
			enabled:             true
			path:                "/v1/audio/voices"
			initialDelaySeconds: 60
			periodSeconds:       30
			timeoutSeconds:      10
			failureThreshold:    5
		}
	}

	// Opt-in: set readAloudWorker.enabled: true and a shared secrets.READ_ALOUD_WORKER_TOKEN
	// (READ_ALOUD_WORKER_URL is auto-wired to http://<name>-read-aloud-worker.<namespace>.svc.cluster.local:8787).
	// The worker is private to the cluster network and runs on CPU (see docs/READ_ALOUD.md for GPU setup).
	// It reads libraries read-only and writes only its own read-aloud folder; libraries mounted elsewhere in
	// the app need the same read-only mount via extraVolumes/extraVolumeMounts and a libraryRoots entry.
	readAloudWorker: {
		// Enable Read-Aloud worker Deployment and Service (requires READ_ALOUD_WORKER_TOKEN)
		enabled: true
		// Number of Read-Aloud worker replicas
		replicaCount: 1
		image: {
			// Read-Aloud worker image repository
			repository: "ghcr.io/bookorbit/bookorbit-read-aloud-worker"
			// Read-Aloud worker image tag
			tag: "latest"
			// Read-Aloud worker image pull policy
			pullPolicy: "IfNotPresent"
		}
		service: {
			// Kubernetes Service type
			type: "ClusterIP"
			// Read-Aloud worker Service port
			port: 8787
		}
		config: {
			// Comma-separated container folders the worker can read books from
			libraryRoots: "/books"
			// CTC alignment device: auto | cpu | cuda | webgpu
			ctcDevice: "auto"
			// CTC alignment dtype
			ctcDtype: "auto"
			// Optional CTC alignment batch size
			ctcBatchSize: ""
			// Optional remote CTC alignment server URL
			ctcServerUrl: ""
		}
		// CPU and memory requests and limits for Read-Aloud worker pods
		resources: {
			limits: {
				memory: "4Gi"
				cpu:    "2000m"
			}
			requests: {
				memory: "1Gi"
				cpu:    "500m"
			}
		}
		// Bearer-token /health probe configuration
		healthCheck: {
			enabled:             true
			initialDelaySeconds: 60
			periodSeconds:       30
			timeoutSeconds:      10
			failureThreshold:    5
		}
	}

	// =========================================================================
	// Application Config (non-secret environment variables)
	// Reference: https://github.com/bookorbit/bookorbit/blob/main/.env.example
	// =========================================================================

	config: {
		// Node runtime environment
		NODE_ENV: "production"
		// Internal HTTP port listened on by BookOrbit
		PORT: 3000
		// PostgreSQL host override (auto-wired to bundled Postgres Service when postgresql.enabled=true)
		POSTGRES_HOST: ""
		// PostgreSQL port
		POSTGRES_PORT: 5432
		// External/public URL used by emails and Kobo endpoints
		APP_URL: "http://bookorbit.example.com"
		// Optional frontend CORS origin when served from a different domain than APP_URL
		CLIENT_URL: ""
		// Container timezone
		TZ: "UTC"
		// Runtime UID for app-managed data folders and Read-Aloud worker
		PUID: 1000
		// Runtime GID for app-managed data folders and Read-Aloud worker
		PGID: 1000
		// Node.js JavaScript heap limit in MB or "auto"
		NODE_MAX_OLD_SPACE_SIZE: "auto"
		// Optional Book Dock folder path
		BOOK_DOCK_PATH: ""
		// Optional container folder used as the top of the library folder picker (e.g. "/books")
		LIBRARY_BROWSE_ROOT: ""
		// Disable username/password login after linking an OIDC admin provider
		DISABLE_LOCAL_AUTH: false
		// Override Read-Aloud worker URL (auto-wired to cluster Service when readAloudWorker.enabled=true)
		READ_ALOUD_WORKER_URL: ""
		// Maximum read-aloud output size in bytes (default 20 GiB)
		READ_ALOUD_MAX_OUTPUT_BYTES: "21474836480"
	}

	// =========================================================================
	// Application Secrets
	// =========================================================================

	secrets: {
		// Existing Secret containing app credentials (skips generating <name>-app-secrets)
		existingSecret: ""
		// Database password (must match postgresql.auth.password when using bundled Postgres)
		POSTGRES_PASSWORD: "change-this-password"
		// JWT signing secret. Replace with a long random value.
		JWT_SECRET: "change-this-to-a-long-random-secret"
		// Bootstrap token required for the initial /api/v1/auth/setup endpoint (x-setup-token header)
		SETUP_BOOTSTRAP_TOKEN: "change-this-to-a-long-random-secret" // openssl rand -base64 32
		// Optional full PostgreSQL connection URI
		DATABASE_URL: ""
		// Shared bearer token between BookOrbit app and Read-Aloud worker (generate: openssl rand -hex 32)
		READ_ALOUD_WORKER_TOKEN: "change-this-read-aloud-token"
		// Optional API key for a remote CTC alignment server
		READ_ALOUD_CTC_SERVER_API_KEY: ""
		// Optional 32-byte hex key for encrypting stored SMTP provider credentials
		EMAIL_ENCRYPTION_KEY: ""
		// Optional 32-byte hex key required before saving download-client or indexer credentials
		BOOK_REQUEST_ENCRYPTION_KEY: ""
		// Optional 32-byte hex key required before saving AI provider keys
		AI_ENCRYPTION_KEY: ""
	}

	// =========================================================================
	// Persistent Storage
	// =========================================================================

	storage: {
		// Library root mounted at /books (rw on app, ro on read-aloud-worker)
		books: {
			// Pre-existing PVC name (skips creating <name>-books-pvc)
			existingClaim: ""
			// PVC size
			size: "50Gi"
			// Access modes (use ReadWriteMany when running readAloudWorker on multi-node clusters)
			accessModes: ["ReadWriteOnce"]
			// StorageClass name (empty uses cluster default)
			storageClassName: ""
		}
		// App-managed data mounted at /data (covers, book-bucket, read-aloud jobs)
		data: {
			// Pre-existing PVC name (skips creating <name>-data-pvc)
			existingClaim: ""
			// PVC size
			size: "10Gi"
			// Access modes (use ReadWriteMany when running readAloudWorker on multi-node clusters)
			accessModes: ["ReadWriteOnce"]
			// StorageClass name (empty uses cluster default)
			storageClassName: ""
		}
	}

	// =========================================================================
	// Security Context
	// =========================================================================

	// Container security context for BookOrbit app (matches docker-compose.yml capabilities)
	securityContext: {
		enabled:                  true
		readOnlyRootFilesystem:   true
		allowPrivilegeEscalation: false
		capabilities: {
			drop: ["ALL"]
			add:  ["CHOWN", "DAC_OVERRIDE", "FOWNER", "SETGID", "SETUID"]
		}
	}

	// =========================================================================
	// Gateway API (HTTPRoute)
	// =========================================================================

	httpRoute: {
		// Enable Gateway API HTTPRoute resource
		enabled: true
		// Annotations attached to the HTTPRoute
		annotations: {}
		// Target Gateway references
		parentRefs: [
			{
				name:        "shared-gtw"
				namespace:   "evocloud-ns"
				sectionName: ""
			},
		]
		// Hostnames matched by the HTTPRoute
		hostnames: [
			"bookorbit.example.com",
		]
		// Path matching rules routed to <name>-app
		rules: [
			{
				matches: [
					{
						path: {
							type:  "PathPrefix"
							value: "/"
						}
					},
				]
			},
		]
	}

	// =========================================================================
	// External Secrets Operator
	// =========================================================================

	externalSecrets: {
		// Enable ExternalSecret resource (requires secrets.existingSecret and secretStoreRef.name)
		enabled: false
		// ExternalSecret API version
		apiVersion: "external-secrets.io/v1"
		// Secret refresh interval
		refreshInterval: "1h"
		secretStoreRef: {
			// Name of the SecretStore or ClusterSecretStore
			name: ""
			// Store kind: ClusterSecretStore | SecretStore
			kind: "ClusterSecretStore"
		}
		target: {
			// Target Secret creation policy
			creationPolicy: "Owner"
		}
	}

	// =========================================================================
	// PostgreSQL Backup (pg_dump to S3 / MinIO)
	// =========================================================================

	backup: {
		// Enable scheduled PostgreSQL backup CronJob
		enabled: false
		// Cron schedule (default: daily at 03:00 UTC)
		schedule: "0 3 * * *"
		// Suspend scheduled backup runs
		suspend: false
		// Concurrency policy: Forbid | Allow | Replace
		concurrencyPolicy: "Forbid"
		// Number of successful finished backup jobs to retain
		successfulJobsHistoryLimit: 3
		// Number of failed finished backup jobs to retain
		failedJobsHistoryLimit: 3
		// Retries before marking a backup job failed
		backoffLimit: 1
		// Filename prefix for compressed backup archives
		archivePrefix: "bookorbit"
		images: {
			// Image providing pg_dump
			postgres: "pgvector/pgvector:pg18-trixie"
			// Image providing MinIO mc uploader
			uploader: "docker.io/minio/mc:latest"
		}
		// CPU and memory requests and limits for backup job containers
		resources: {
			limits: {
				memory: "512Mi"
				cpu:    "500m"
			}
			requests: {
				memory: "128Mi"
				cpu:    "100m"
			}
		}
		serviceAccount: {
			// Create a dedicated ServiceAccount for backup jobs
			create: true
			// Override ServiceAccount name (defaults to <name>-backup)
			name: ""
			// Annotations for Pod Identity / IRSA (e.g. eks.amazonaws.com/role-arn)
			annotations: {}
			// Mount Kubernetes API token into backup pods (set true if required by Pod Identity)
			automountServiceAccountToken: false
		}
		// Extra arguments passed to pg_dump
		pgDumpArgs: ["--no-owner", "--no-privileges"]
		s3: {
			// S3-compatible endpoint URL (e.g. https://s3.amazonaws.com or https://minio.local:9000)
			endpoint: ""
			// S3 region
			region: "us-east-1"
			// Target S3 bucket name
			bucket: ""
			// Key prefix inside the bucket
			prefix: "bookorbit"
			// Automatically create the bucket if it does not exist
			createBucketIfNotExists: true
			// Existing Secret containing S3 accessKey and secretKey
			existingSecret: ""
			// Key in existingSecret for the S3 access key
			existingSecretAccessKeyKey: "access-key"
			// Key in existingSecret for the S3 secret key
			existingSecretSecretKeyKey: "secret-key"
			// Inline S3 access key (ignored when existingSecret or credentialsFromPodIdentity is set)
			accessKey: ""
			// Inline S3 secret key (ignored when existingSecret or credentialsFromPodIdentity is set)
			secretKey: ""
			// Use EKS Pod Identity or IRSA instead of static S3 credentials
			credentialsFromPodIdentity: false
		}
	}
}
