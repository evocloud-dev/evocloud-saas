// Default values for Forgejo.
// Note that this file must have no imports and all values must be concrete.
// Reference: https://code.forgejo.org/forgejo-helm/forgejo-helm
// https://code.forgejo.org/forgejo-helm/forgejo-helm#dependencies

@if(!debug)

package main

values: {
	// Global
	// global.imageRegistry: global image registry override
	// global.imagePullSecrets: global image pull secrets override; can be extended by `imagePullSecrets`
	// global.storageClass: global storage class override
	// global.hostAliases: global hostAliases which will be added to the pod's hosts files
	global: {
		imageRegistry: ""
		// E.g.
		// imagePullSecrets: [
		//   "myRegistryKeySecretName",
		// ]
		imagePullSecrets: []
		storageClass:     ""
		hostAliases:      []
		// hostAliases: [
		//   {
		//     ip: "192.168.137.2"
		//     hostnames: ["example.com"]
		//   },
		// ]
	}

	// String to fully override namespace
	namespaceOverride: ""

	// Cluster domain
	clusterDomain: "cluster.local"

	// Strategy
	// Do not use `RollingUpdate` for `strategy.type`, it will cause issues with the deployment.
	strategy: {
		type: "Recreate"
		rollingUpdate: {
			maxSurge:       "100%"
			maxUnavailable: 0
		}
	}

	// Image
	// image.registry: image registry, e.g. gcr.io, docker.io
	// image.repository: Image to start for this pod
	// image.tag: Visit: https://code.forgejo.org/forgejo/-/packages/container/forgejo/versions
	// image.digest: Image digest. Allows to pin the given image tag. Useful for having control over mutable tags like `latest`
	// image.pullPolicy: Image pull policy
	// image.rootless: Whether or not to pull the rootless version of Forgejo
	// image.fullOverride: Completely overrides the image registry, path/image, tag and digest. Adjust `image.rootless` accordingly.
	image: {
		registry:   "code.forgejo.org"
		repository: "forgejo/forgejo"
		// Overrides the image tag whose default is the chart appVersion.
		// https://code.forgejo.org/forgejo/forgejo/releases
		tag:          "17.0.5"
		digest:       ""
		pullPolicy:   "IfNotPresent"
		rootless:     true
		fullOverride: ""
	}

	// Secret to use for pulling the image
	imagePullSecrets: []

	// Security
	// Security context is only usable with rootless image due to image design.
	// podSecurityContext.fsGroup: Set the shared file system group for all containers in the pod.
	podSecurityContext: {
		fsGroup: 1000
	}

	// containerSecurityContext: Security context
	containerSecurityContext: {
		allowPrivilegeEscalation: false
		capabilities: {
			drop: ["ALL"]
			// Add the SYS_CHROOT capability for root and rootless images if you intend to
			// run pods on nodes that use the container runtime cri-o. Otherwise, you will
			// get an error message from the SSH server that it is not possible to read from
			// the repository.
			// https://gitea.com/gitea/helm-chart/issues/161
			add: ["SYS_CHROOT"]
		}
		privileged:             false
		readOnlyRootFilesystem: true
		runAsGroup:             1000
		runAsNonRoot:           true
		runAsUser:              1000
	}

	// DEPRECATED: The securityContext variable has been split into two:
	// - containerSecurityContext
	// - podSecurityContext
	// Run init and Forgejo containers as a specific securityContext
	securityContext: {}

	// Pod disruption budget
	podDisruptionBudget: {
		maxUnavailable: 1
		// minAvailable: 1
	}

	// Service
	service: {
		// service.http.type: Kubernetes service type for web traffic
		// service.http.port: Port number for web traffic
		// service.http.clusterIP: ClusterIP setting for http autosetup for deployment
		// service.http.loadBalancerIP: LoadBalancer IP setting
		// service.http.nodePort: NodePort for http service
		// service.http.externalTrafficPolicy: If `service.http.type` is `NodePort` or `LoadBalancer`, set this to `Local` to enable source IP preservation
		// service.http.externalIPs: External IPs for service
		// service.http.ipFamilyPolicy: HTTP service dual-stack policy
		// service.http.ipFamilies: HTTP service dual-stack family selection
		// service.http.loadBalancerSourceRanges: Source range filter for http loadbalancer
		// service.http.annotations: HTTP service annotations
		// service.http.labels: HTTP service additional labels
		// service.http.loadBalancerClass: Loadbalancer class
		// service.http.extraPorts: Additional ports
		http: {
			type:                     "ClusterIP"
			port:                     3000
			clusterIP:                ""
			loadBalancerIP:           ""
			nodePort:                 0
			externalTrafficPolicy:    ""
			externalIPs:              []
			ipFamilyPolicy:           ""
			ipFamilies:               []
			loadBalancerSourceRanges: []
			annotations:              {}
			labels:                   {}
			loadBalancerClass:        ""
			extraPorts:               []
		}
		// service.ssh.type: Kubernetes service type for ssh traffic
		// service.ssh.port: Port number for ssh traffic
		// service.ssh.clusterIP: ClusterIP setting for ssh autosetup for deployment
		// service.ssh.loadBalancerIP: LoadBalancer IP setting
		// service.ssh.nodePort: NodePort for ssh service
		// service.ssh.externalTrafficPolicy: If `service.ssh.type` is `NodePort` or `LoadBalancer`, set this to `Local` to enable source IP preservation
		// service.ssh.externalIPs: External IPs for service
		// service.ssh.ipFamilyPolicy: SSH service dual-stack policy
		// service.ssh.ipFamilies: SSH service dual-stack family selection
		// service.ssh.hostPort: HostPort for ssh service
		// service.ssh.loadBalancerSourceRanges: Source range filter for ssh loadbalancer
		// service.ssh.annotations: SSH service annotations
		// service.ssh.labels: SSH service additional labels
		// service.ssh.loadBalancerClass: Loadbalancer class
		ssh: {
			type:                     "ClusterIP"
			port:                     22
			clusterIP:                ""
			loadBalancerIP:           ""
			nodePort:                 0
			externalTrafficPolicy:    ""
			externalIPs:              []
			ipFamilyPolicy:           ""
			ipFamilies:               []
			hostPort:                 0
			loadBalancerSourceRanges: []
			annotations:              {}
			labels:                   {}
			loadBalancerClass:        ""
		}
	}

	// Enables Gateway API HTTPRoute as a replacement for traditional Ingress resources
	// httpRoute.enabled: Enables Gateway API HTTPRoute as a replacement for traditional Ingress resources
	// httpRoute.annotations: Annotations to add to the HTTPRoute resource
	// httpRoute.parentRefs: List of parentRefs for the HTTPRoute, typically referencing the Gateway(name, namespace)
	// httpRoute.hostnames: Hostnames this HTTPRoute applies to
	// httpRoute.matches.path.type: Type of path match (e.g., PathPrefix or Exact or RegularExpression)
	// httpRoute.matches.path.value: Path value for matching incoming requests
	// httpRoute.matches.timeouts: Object containing timeouts
	// httpRoute.filters: Filters to apply on HTTP requests, such as header rewrites or request redirects
	// httpRoute.port: Target port for HTTPRoute. Must be a port number.
	// httpRoute.terminate: Whether the Gateway listener terminates the TLS connection. This just affects the forgejo `ROOT_URL` configuration.
	httpRoute: {
		enabled:     false
		annotations: {}
		parentRefs: [
			{
				name:      "shared-gtw"
				namespace: "evocloud-ns"
			},
		]
		hostnames: ["forgejo.example.com"]
		// hostnames: ["my-filter.example.com"]
		matches: {
			path: {
				type:  "PathPrefix"
				value: "/"
			}
			timeouts: {}
			// request: "10s"        // Maximum time the Gateway waits to complete the full client request and response cycle.
			// backendRequest: "10s" // Maximum time the Gateway waits for a response from the backend service.
		}
		filters: []
		// filters: [
		//   {
		//     type: "RequestHeaderModifier"
		//     requestHeaderModifier: {
		//       set: [{name: "X-Forwarded-Proto", value: "https"}]
		//     }
		//   },
		// ]
		terminate: false
	}

	// Enables Gateway API TCPRoute for SSH traffic
	// tcpRoute.enabled: Enables Gateway API TCPRoute for SSH traffic
	// tcpRoute.annotations: Annotations to add to the TCPRoute resource
	// tcpRoute.parentRefs: List of parentRefs for the TCPRoute, typically referencing the Gateway (name, namespace, sectionName)
	// tcpRoute.port: Target port for TCPRoute. Must be a port number. Defaults to service.ssh.port.
	tcpRoute: {
		enabled:     false
		annotations: {}
		parentRefs: [
			{
				name:        "shared-gtw"
				namespace:   "evocloud-ns"
				sectionName: "ssh" // name of the Gateway listener for SSH
			},
		]
		port: 22
	}

	// Route
	// route.enabled: Enable route
	// route.annotations: Route annotations
	// route.host: Host to use for the route (will be assigned automatically by OKD / OpenShift if not defined)
	// route.wildcardPolicy: Wildcard policy if any for the route, currently only 'Subdomain' or 'None' is allowed.
	// route.tls.termination: termination type
	// route.tls.insecureEdgeTerminationPolicy: the desired behavior for insecure connections to a route (e.g. with http)
	// route.tls.existingSecret: the name of a predefined secret of type kubernetes.io/tls (if defined, certificate, caCertificate and privateKey are ignored)
	// route.tls.certificate: PEM encoded single certificate
	// route.tls.privateKey: PEM encoded private key
	// route.tls.caCertificate: PEM encoded CA certificate or chain that issued the certificate
	// route.tls.destinationCACertificate: PEM encoded CA certificate used to verify the authenticity of final end point when 'termination' is set to 'passthrough'
	route: {
		enabled:     false
		annotations: {}
		host:        ""
		tls: {
			termination:                   "edge"
			insecureEdgeTerminationPolicy: "Redirect"
			existingSecret:                ""
			certificate:                   ""
			// certificate: """
			// -----BEGIN CERTIFICATE-----
			// ...
			// -----END CERTIFICATE-----
			// """
			privateKey: ""
			// privateKey: """
			// -----BEGIN PRIVATE KEY-----
			// ...
			// -----END PRIVATE KEY-----
			// """
			caCertificate: ""
			// caCertificate: """
			// -----BEGIN CERTIFICATE-----
			// ...
			// -----END CERTIFICATE-----
			// """
			destinationCACertificate: ""
			// destinationCACertificate: """
			// -----BEGIN CERTIFICATE-----
			// ...
			// -----END CERTIFICATE-----
			// """
		}
	}

	// Deployment
	// Do not set `replicaCount` greater than `1`, Forgejo is not HA ready and this will cause issues with the deployment.
	// resources: Kubernetes resources
	resources: {
		limits: {
			cpu:    "1000m"
			memory: "512Mi"
		}
		requests: {
			cpu:    "100m"
			memory: "256Mi"
		}
	}

	// Use an alternate scheduler, e.g. "stork".
	// ref: https://kubernetes.io/docs/tasks/administer-cluster/configure-multiple-schedulers/
	schedulerName: ""

	// NodeSelector for the deployment
	nodeSelector: {}

	// Tolerations for the deployment
	tolerations: []

	// Affinity for the deployment
	affinity: {}

	// TopologySpreadConstraints for the deployment
	topologySpreadConstraints: []

	// dnsPolicy for the deployment
	dnsPolicy: ""

	// dnsConfig for the deployment
	dnsConfig: {}

	// priorityClassName for the deployment
	priorityClassName: ""

	// deployment.env: Additional environment variables to pass to containers
	// deployment.terminationGracePeriodSeconds: How long to wait until forcefully kill the pod
	// deployment.labels: Labels for the deployment
	// deployment.annotations: Annotations for the Forgejo deployment to be created
	deployment: {
		env: []
		// env: [{name: "VARIABLE", value: "my-value"}]
		terminationGracePeriodSeconds: 60
		labels:                        {}
		annotations:                   {}
	}

	// Number of replicas for the deployment
	replicaCount: 1

	// ServiceAccount
	// serviceAccount.create: Enable the creation of a ServiceAccount
	// serviceAccount.name: Name of the created ServiceAccount, defaults to release name. Can also link to an externally provided ServiceAccount that should be used.
	// serviceAccount.automountServiceAccountToken: Enable/disable auto mounting of the service account token
	// serviceAccount.imagePullSecrets: Image pull secrets, available to the ServiceAccount
	// serviceAccount.annotations: Custom annotations for the ServiceAccount
	// serviceAccount.labels: Custom labels for the ServiceAccount
	serviceAccount: {
		create:                       true
		name:                         ""
		automountServiceAccountToken: false
		imagePullSecrets:             []
		// imagePullSecrets: [{name: "private-registry-access"}]
		annotations: {}
		labels:      {}
	}

	// Persistence
	// persistence.enabled: Enable persistent storage
	// persistence.create: Whether to create the persistentVolumeClaim for shared storage
	// persistence.mount: Whether the persistentVolumeClaim should be mounted (even if not created)
	// persistence.claimName: Use an existing claim to store repository information
	// persistence.size: Size for persistence to store repo information
	// persistence.accessModes: AccessMode for persistence
	// persistence.labels: Labels for the persistence volume claim to be created
	// persistence.annotations.helm.sh/resource-policy: Resource policy for the persistence volume claim
	// persistence.storageClass: Name of the storage class to use
	// persistence.subPath: Subdirectory of the volume to mount at
	// persistence.volumeName: Name of persistent volume in PVC
	persistence: {
		enabled:      true
		create:       true
		mount:        true
		claimName:    "gitea-shared-storage"
		size:         "10Gi"
		accessModes:  ["ReadWriteOnce"]
		labels:       {}
		storageClass: ""
		subPath:      ""
		volumeName:   ""
		annotations: {
			"helm.sh/resource-policy": "keep"
		}
	}

	// Additional sidecar containers to run in the pod
	extraContainers: []
	// extraContainers: [
	//   {
	//     name: "sidecar-bob"
	//     image: "busybox"
	//     command: ["/bin/sh", "-c", "echo \"Hello world\"; sleep 86400"]
	//   },
	// ]

	// Additional volumes to mount to the Forgejo deployment
	extraVolumes: []
	// extraVolumes: [
	//   {
	//     name: "postgres-ssl-vol"
	//     secret: {secretName: "forgejo-postgres-ssl"}
	//   },
	// ]

	// Mounts that are only mapped into the Forgejo runtime/main container, to e.g. override custom templates.
	extraContainerVolumeMounts: []

	// Mounts that are only mapped into the init-containers. Can be used for additional preconfiguration.
	extraInitVolumeMounts: []

	// DEPRECATED: The extraVolumeMounts variable has been split into two:
	// - extraContainerVolumeMounts
	// - extraInitVolumeMounts
	// As an example, can be used to mount a client cert when connecting to an external Postgres server.
	extraVolumeMounts: []
	// extraVolumeMounts: [
	//   {
	//     name: "postgres-ssl-vol"
	//     readOnly: true
	//     mountPath: "/pg-ssl"
	//   },
	// ]

	// Init
	// initPreScript: Bash shell script copied verbatim to the start of the init-container.
	initPreScript: ""
	// initPreScript: """
	//   mkdir -p /data/git/.postgresql
	//   cp /pg-ssl/* /data/git/.postgresql/
	//   chown -R git:git /data/git/.postgresql/
	//   chmod 400 /data/git/.postgresql/postgresql.key
	// """

	// initContainers.resources: Kubernetes resource limits and requests for init containers
	initContainers: {
		resources: {
			limits: {
				cpu:    "500m"
				memory: "256Mi"
			}
			requests: {
				cpu:    "100m"
				memory: "128Mi"
			}
		}
	}

	// Configure commit/action signing prerequisites
	// Signing
	// signing.enabled: Enable commit/action signing
	// signing.gpgHome: GPG home directory
	// signing.privateKey: Inline private GPG key for signed internal Git activity
	// signing.existingSecret: Use an existing secret to store the value of `signing.privateKey`
	// signing.ssh.privateKey: Inline private SSH key for signed internal Git activity
	// signing.ssh.existingSecret: Use an existing secret to store the value of `signing.ssh.privateKey`
	signing: {
		enabled:    false
		gpgHome:    "/data/git/.gnupg"
		privateKey: ""
		// privateKey: """
		//   -----BEGIN PGP PRIVATE KEY BLOCK-----
		//   ...
		//   -----END PGP PRIVATE KEY BLOCK-----
		// """
		existingSecret: ""
		ssh: {
			privateKey:     ""
			existingSecret: ""
		}
	}

	// Gitea
	gitea: {
		// gitea.admin.username: Username for the Forgejo admin user
		// gitea.admin.existingSecret: Use an existing secret to store admin user credentials
		// gitea.admin.password: Password for the Forgejo admin user
		// gitea.admin.email: Email for the Forgejo admin user
		// gitea.admin.passwordMode: Mode for how to set/update the admin user password. Options are: initialOnlyNoReset, initialOnlyRequireReset, and keepUpdated
		admin: {
			// existingSecret: "gitea-admin-secret"
			existingSecret: ""
			username:       "gitea_admin"
			password:        "Changeit@123."
			email:          "gitea@local.domain"
			passwordMode:   "keepUpdated"
		}

		// gitea.metrics.enabled: Enable Forgejo metrics
		// gitea.metrics.serviceMonitor.enabled: Enable Forgejo metrics service monitor
		// gitea.metrics.serviceMonitor.namespace: Namespace in which Prometheus is running
		metrics: {
			enabled: false
			serviceMonitor: {
				enabled:   false
				namespace: ""
				// additionalLabels: {
				//   "prometheus-release": "prom1"
				// }
				additionalLabels: {}
			}
		}

		// LDAP configuration
		ldap: []
		// ldap: [
		//   {
		//     name: "LDAP 1"
		//     existingSecret: ""
		//     securityProtocol: ""
		//     host: ""
		//     port: 389
		//     userSearchBase: ""
		//     userFilter: ""
		//     adminFilter: ""
		//     emailAttribute: ""
		//     bindDn: ""
		//     bindPassword: ""
		//     usernameAttribute: ""
		//     publicSSHKeyAttribute: ""
		//   },
		// ]

		// Either specify inline `key` and `secret` or refer to them via `existingSecret`
		// OAuth configuration
		oauth: []
		// oauth: [
		//   {
		//     name: "OAuth 1"
		//     provider: ""
		//     key: ""
		//     secret: ""
		//     existingSecret: ""
		//     autoDiscoverUrl: ""
		//     useCustomUrls: false
		//     customAuthUrl: ""
		//     customTokenUrl: ""
		//     customProfileUrl: ""
		//     customEmailUrl: ""
		//   },
		// ]

		// Additional configuration from secret or configmap
		// additionalConfigSources: [
		//   {secret: {secretName: "gitea-app-ini-oauth"}},
		//   {configMap: {name: "gitea-app-ini-plaintext"}},
		// ]

		// Additional configuration sources from environment variables
		// Example for injecting DB password from a Kubernetes Secret:
		// additionalConfigFromEnvs: [
		//   {
		//     name: "FORGEJO__DATABASE__PASSWD"
		//     valueFrom: secretKeyRef: {
		//       name: "postgres-secret"
		//       key:  "password"
		//     }
		//   },
		// ]

		// Annotations for the Forgejo pod
		podAnnotations: {}

		// Configure OpenSSH's log level. Only available for root-based Forgejo image.
		ssh: {
			logLevel: "INFO"
		}

		// `app.ini` overrides
		// Every value described in the Cheat Sheet (https://forgejo.org/docs/latest/admin/config-cheat-sheet/)
		// can be set here. Configuration sections map to (lowercased) blocks,
		// while the keys themselves remain in all caps.
		config: {
			// values in the DEFAULT section
			// (https://forgejo.org/docs/latest/admin/config-cheat-sheet/#overall-default)
			// are un-namespaced

			// Application name, used in the page title
			APP_NAME: "Forgejo: Beyond coding. We forge."

			// Application run mode, affects performance and debugging: `dev` or `prod`
			RUN_MODE: "prod"

			// General repository settings
			repository: {}

			// Cross-origin resource sharing settings
			cors: {}

			// User interface settings
			ui: {}

			// Markdown parser settings
			markdown: {}

			// General server settings
			server: {
				SSH_PORT:        22   // rootful image
				SSH_LISTEN_PORT: 2222 // rootless image
			}

			// Database configuration (defaults to sqlite3 when cnpg.enabled and postgresql.enabled are both false)
			// Supported DB_TYPE values: sqlite3 (default), postgres (for cnpg.enabled, postgresql.enabled, or external Postgres), mysql, mssql
			database: {
				DB_TYPE: "sqlite3" // set to "postgres" when enabling cnpg, postgresql, or an external Postgres DB
				// HOST:     "postgres.default.svc.cluster.local:5432"
				// NAME:     "forgejo"
				// USER:     "forgejo"
				// PASSWD:   "" // Prefer gitea.additionalConfigFromEnvs (FORGEJO__DATABASE__PASSWD) or additionalConfigSources
				// SCHEMA:   "" // optional (PostgreSQL schema)
				// SSL_MODE: "disable"
			}

			// Settings for what content is indexed and how
			indexer: {}

			// Job queue configuration (defaults to level when redis.enabled is false)
			// Standalone: redis://<url>:<port>/0
			// Sentinel:   redis+sentinel://<url>:<port>/0?mastername=<mastername>
			// Cluster:    redis+cluster://<url>:<port>/0
			queue: {
				TYPE: "level" // set to "redis" when enabling redis.enabled or an external Redis/Valkey
				// CONN_STR: "" // auto-populated when redis.enabled is true
			}

			// Admin user settings
			admin: {}

			// Site security settings
			security: {}

			// Settings for the camo (https://github.com/cactus/go-camo) media proxy server (disabled by default)
			camo: {}

			// Configuration for authentication with OpenID (disabled by default)
			openid: {}

			// OAuth2 client settings
			oauth2_client: {}

			// Configuration for miscellaneous Forgejo services
			service: {}

			// SSH minimum key sizes
			"ssh.minimum_key_sizes": {}

			// Webhook settings
			webhook: {}

			// Mailer configuration (disabled by default)
			mailer: {}

			// Configuration for handling incoming mail (disabled by default)
			"email.incoming": {}

			// Cache configuration (defaults to memory when redis.enabled is false)
			// Standalone: redis://<url>:<port>/1
			// Sentinel:   redis+sentinel://<url>:<port>/1?mastername=<mastername>
			// Cluster:    redis+cluster://<url>:<port>/0
			cache: {
				// ENABLED: true
				ADAPTER: "memory" // set to "redis" when enabling redis.enabled or an external Redis/Valkey
				// HOST: "" // auto-populated when redis.enabled is true
			}

			// Session/cookie handling (defaults to memory when redis.enabled is false)
			// Standalone: redis://<url>:<port>/2
			// Sentinel:   redis+sentinel://<url>:<port>/2?mastername=<mastername>
			// Cluster:    redis+cluster://<url>:<port>/0
			session: {
				PROVIDER: "memory" // set to "redis" when enabling redis.enabled or an external Redis/Valkey
				// PROVIDER_CONFIG: "" // auto-populated when redis.enabled is true
			}

			// User avatar settings
			picture: {}

			// Project board defaults
			project: {}

			// Issue and PR attachment configuration
			attachment: {}

			// Logging configuration
			log: {}

			// Cron job configuration
			cron: {}

			// Global settings for Git
			git: {}

			// Settings for the Prometheus endpoint (disabled by default)
			metrics: {}

			// Settings for the Swagger API documentation endpoints
			api: {}

			// Settings for the OAuth2 provider (https://forgejo.org/docs/latest/admin/oauth2-provider/)
			oauth2: {}

			// Internationalization settings
			i18n: {}

			// Configuration for advanced markup processors
			markup: {}

			// File extension to language mapping overrides for syntax highlighting
			"highlight.mapping": {}

			// Locale settings
			time: {}

			// Settings for Git repository migrations
			migrations: {}

			// Federation configuration
			federation: {}

			// Package registry settings
			packages: {}

			// Configuration for repository mirroring
			mirror: {}

			// Large File Storage configuration
			lfs: {}

			// Repository avatar storage configuration
			"repo-avatar": {}

			// User/org avatar storage configuration
			avatar: {}

			// General storage settings
			storage: {}

			// Proxy configuration (disabled by default)
			proxy: {}

			// Configuration for Forgejo Actions (https://forgejo.org/docs/latest/user/actions/)
			actions: {}

			// Uncategorized configuration options
			other: {}
		}

		// LivenessProbe
		// Modify the liveness probe for your needs or completely disable it.
		livenessProbe: {
			enabled: true
			tcpSocket: {
				port: "http"
			}
			initialDelaySeconds: 200
			timeoutSeconds:      1
			periodSeconds:       10
			successThreshold:    1
			failureThreshold:    10
		}

		// ReadinessProbe
		// Modify the readiness probe for your needs or completely disable it.
		readinessProbe: {
			enabled: true
			httpGet: {
				path: "/api/healthz"
				port: "http"
			}
			initialDelaySeconds: 5
			timeoutSeconds:      1
			periodSeconds:       10
			successThreshold:    1
			failureThreshold:    3
		}

		// StartupProbe
		// Enable and modify the startup probe for your needs.
		startupProbe: {
			enabled: false
			tcpSocket: {
				port: "http"
			}
			initialDelaySeconds: 60
			timeoutSeconds:      1
			periodSeconds:       10
			successThreshold:    1
			failureThreshold:    10
		}
	}

	// Bundled CloudNativePG Cluster (optional; requires CloudNativePG operator)
	cnpg: main: {
		enabled:      false
		user:         "forgejo"
		database:     "forgejo"
		// password: "" // auto-derived deterministic 30-char password if unset
		instances:    1
		storage:      "10Gi"
		walStorage:   "10Gi"
		storageClass: ""
		image: {
			repository: "ghcr.io/cloudnative-pg/postgresql"
			tag:        "17.2"
			digest:     ""
		}
		securityContext: {
			container: {
				runAsUser:  26
				runAsGroup: 26
			}
		}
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
	}

	// Bundled standalone PostgreSQL StatefulSet (optional; mutually exclusive with cnpg)
	postgresql: {
		enabled: false
		image: {
			repository: "docker.io/library/postgres"
			tag:        "17-alpine"
			pullPolicy: "IfNotPresent"
		}
		auth: {
			database:                  "forgejo"
			username:                  "forgejo"
			// password: "" // auto-derived deterministic 30-char password if unset
			existingSecret:            ""
			existingSecretPasswordKey: "POSTGRES_PASSWORD"
		}
		persistence: {
			enabled:      true
			size:         "10Gi"
			storageClass: ""
			accessModes:  ["ReadWriteOnce"]
		}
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
	}

	// Bundled standalone Valkey/Redis StatefulSet (optional)
	redis: {
		enabled: false
		image: {
			repository: "docker.io/valkey/valkey"
			tag:        "9.2"
			pullPolicy: "IfNotPresent"
		}
		auth: {
			enabled:                   true
			// password: "" // auto-derived deterministic 30-char password if unset
			existingSecret:            ""
			existingSecretPasswordKey: "redis-password"
		}
		persistence: {
			enabled:      true
			size:         "2Gi"
			storageClass: ""
			accessModes:  ["ReadWriteOnce"]
		}
		args: ["--maxmemory", "256mb", "--maxmemory-policy", "allkeys-lru"]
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

	// Advanced
	// test.enabled: Whether to use test-connection Job.
	// test.image.name: Image name for the wget container used in the test-connection Job.
	// test.image.tag: Image tag for the wget container used in the test-connection Job.
	test: {
		enabled: false
		image: {
			name: "busybox"
			tag:  "latest"
		}
	}

	// Array of extra objects to deploy with the release.
	extraDeploy: []
}
