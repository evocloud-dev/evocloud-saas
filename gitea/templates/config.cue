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

	// Cluster DNS domain (mirrors helm-gitea clusterDomain).
	clusterDomain: *"cluster.local" | string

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
		envFrom:             *[] | [...corev1.#EnvFromSource]
		// Arbitrary app.ini overrides mapped to GITEA__<section>__<key> env vars (mirrors helm-gitea gitea.config).
		config: *{} | {[string]: {[string]: string | int | bool}}
		// Prometheus metrics and ServiceMonitor (mirrors helm-gitea gitea.metrics).
		metrics: {
			enabled: *false | bool
			token:   *"" | string
			serviceMonitor: {
				enabled:          *false | bool
				additionalLabels: *{} | timoniv1.#Labels
				interval:         *"" | string
				relabelings:      *[] | [...{...}]
				scheme:           *"" | string
				scrapeTimeout:    *"" | string
				tlsConfig:        *{} | {...}
			}
		}
		// GPG commit signing Secret (mirrors helm-gitea secrets.gpg).
		gpg: {
			enabled: *false | bool
			existingSecret: {
				enabled:       *false | bool
				secretName:    *"" | string
				gpgHomeKey:    *"gpgHome" | string
				privateKeyKey: *"privateKey" | string
			}
			gpgHome:    *"/var/lib/gitea/git/.gnupg" | string
			privateKey: *"" | string
		}
		// LDAP / Active Directory auth sources (mirrors helm-gitea gitea.ldap).
		ldap: *[] | [...#GiteaLdap]
		// OAuth2 / OIDC auth sources (mirrors helm-gitea gitea.oauth).
		oauth: *[] | [...#GiteaOauth]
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
		mode: *"auto" | "sqlite" | "external" | "postgresql" | "mysql" | "cloudnativepg"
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
			type:                     *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
			port:                     *3000 | int & >0 & <=65535
			clusterIP?:               string
			loadBalancerIP?:          string
			nodePort:                 *"" | "" | (int & >=30000 & <=32767)
			externalTrafficPolicy?:   "Cluster" | "Local"
			externalIPs:              *[] | [...string]
			loadBalancerSourceRanges: *[] | [...string]
			loadBalancerClass?:       string
			annotations:              *{} | timoniv1.#Annotations
			labels:                   *{} | timoniv1.#Labels
			ipFamilyPolicy?:          "SingleStack" | "PreferDualStack" | "RequireDualStack"
			ipFamilies:               *[] | [...("IPv4" | "IPv6")]
		}
		ssh: {
			enabled:                  *true | bool
			type:                     *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
			port:                     *2222 | int & >0 & <=65535
			clusterIP?:               string
			loadBalancerIP?:          string
			nodePort:                 *"" | "" | (int & >=30000 & <=32767)
			hostPort?:                int & >0 & <=65535
			externalTrafficPolicy?:   "Cluster" | "Local"
			externalIPs:              *[] | [...string]
			loadBalancerSourceRanges: *[] | [...string]
			loadBalancerClass?:       string
			annotations:              *{} | timoniv1.#Annotations
			labels:                   *{} | timoniv1.#Labels
			ipFamilyPolicy?:          "SingleStack" | "PreferDualStack" | "RequireDualStack"
			ipFamilies:               *[] | [...("IPv4" | "IPv6")]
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

	// Pod scheduling & deployment tuning (mirrors helm-gitea deployment.*).
	nodeSelector:                  *{} | {[string]: string}
	tolerations:                   *[] | [...corev1.#Toleration]
	affinity?:                     corev1.#Affinity
	priorityClassName:             *"" | string
	schedulerName:                 *"" | string
	topologySpreadConstraints:     *[] | [...corev1.#TopologySpreadConstraint]
	dnsConfig?:                    corev1.#PodDNSConfig
	hostAliases:                   *[] | [...corev1.#HostAlias]
	terminationGracePeriodSeconds: *60 | int & >=0
	extraContainers:               *[] | [...corev1.#Container]
	extraVolumes:                  *[] | [...corev1.#Volume]
	extraVolumeMounts:             *[] | [...corev1.#VolumeMount]

	// PodDisruptionBudget (mirrors helm-gitea podDisruptionBudget).
	podDisruptionBudget: {
		enabled:         *false | bool
		minAvailable?:   int | string
		maxUnavailable?: int | string
	}

	// CloudNativePG Cluster (mirrors helm-gitea cloudnativePG).
	cloudnativePG: {
		enabled:     *false | bool
		annotations: *{} | timoniv1.#Annotations
		labels:      *{} | timoniv1.#Labels
		image: {
			registry:   *"ghcr.io" | string
			repository: *"cloudnative-pg/postgresql" | string
			tag:        *"18.0" | string
		}
		instances: *3 | int & >=1
		credentials: {
			database: *"gitea" | string
			username: *"gitea" | string
			existingSecret: {
				enabled:     *false | bool
				secretName:  *"" | string
				passwordKey: *"password" | string
			}
			new: {
				annotations: *{} | timoniv1.#Annotations
				labels:      *{} | timoniv1.#Labels
				password:    *"gitea" | string
			}
		}
		postgresql: {
			parameters: *{} | {[string]: string}
		}
		storage: {
			size:         *"10Gi" | string
			storageClass: *"" | string
		}
		walStorage: {
			enabled:      *false | bool
			size:         *"2Gi" | string
			storageClass: *"" | string
		}
		affinity?:                 corev1.#Affinity
		priorityClassName:         *"" | string
		monitoring: enablePodMonitor: *false | bool
		resources?:                corev1.#ResourceRequirements
		topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]
	}

	// Valkey cache/session/queue backend (mirrors helm-gitea valkey).
	valkey: {
		enabled: *false | bool
		image: {
			registry:   *"docker.io" | string
			repository: *"valkey/valkey" | string
			tag:        *"8.1-alpine" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		auth: {
			enabled: *true | bool
			aclUsers: default: {
				permissions: *"~* &* +@all" | string
				password:    *"changeme" | string
			}
		}
		service: {
			port: *6379 | int & >0 & <=65535
		}
		dataStorage: {
			enabled:       *false | bool
			className:     *"" | string
			requestedSize: *"8Gi" | string
		}
		replica: {
			enabled:  *false | bool
			replicas: *3 | int & >=1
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
		metrics: {
			enabled: *false | bool
			exporter: image: {
				registry:   *"ghcr.io" | string
				repository: *"oliver006/redis_exporter" | string
				tag:        *"v1.67.0" | string
			}
		}
	}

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

	// Gateway API HTTPRoute, TCPRoute, BackendTLSPolicy, and ClientSettingsPolicy.
	gateway: {
		enabled:     *false | bool
		annotations: *{} | timoniv1.#Annotations
		tls:         *false | bool
		parentRefs:  *[] | [...#GatewayParentRef]
		hostnames:   *[] | [...string]
		path:        *"/" | string
		pathType:    *"PathPrefix" | "Exact" | "RegularExpression"
		rules:       *[] | [...#GatewayRule]
		tcpRoute: {
			enabled:     *false | bool
			annotations: *{} | timoniv1.#Annotations
			labels:      *{} | timoniv1.#Labels
			parentRefs:  *[] | [...#GatewayParentRef]
			rules:       *[] | [...{...}]
		}
		backendTLSPolicy: {
			enabled:     *false | bool
			annotations: *{} | timoniv1.#Annotations
			labels:      *{} | timoniv1.#Labels
			targetRefs:  *[] | [...{...}]
			validation:  *{} | {...}
		}
		clientSettingsPolicy: {
			enabled:     *false | bool
			annotations: *{} | timoniv1.#Annotations
			labels:      *{} | timoniv1.#Labels
			targetRef:   *{} | {...}
			body:        *{} | {...}
		}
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

	_hasExternal:      database.external.host != "" || database.external.existingSecret != ""
	_hasPostgresql:    postgresql.enabled
	_hasMysql:         mysql.enabled
	_hasCloudnativePG: cloudnativePG.enabled

	// Auto-mode ambiguity check: at most one database backend may be configured.
	if database.mode == "auto" {
		_validateNoAmbiguousDb: true & !(_hasExternal && _hasPostgresql) & !(_hasExternal && _hasMysql) & !(_hasExternal && _hasCloudnativePG) & !(_hasPostgresql && _hasMysql) & !(_hasPostgresql && _hasCloudnativePG) & !(_hasMysql && _hasCloudnativePG)
	}
	if database.mode == "sqlite" {
		_validateSqliteExclusive: true & !_hasExternal & !_hasPostgresql & !_hasMysql & !_hasCloudnativePG
	}
	if database.mode == "external" {
		_validateExternalRequired:  true & _hasExternal
		_validateExternalExclusive: true & !_hasPostgresql & !_hasMysql & !_hasCloudnativePG
	}
	if database.mode == "postgresql" {
		_validatePostgresqlRequired:  true & _hasPostgresql
		_validatePostgresqlExclusive: true & !_hasExternal & !_hasMysql & !_hasCloudnativePG
	}
	if database.mode == "mysql" {
		_validateMysqlRequired:  true & _hasMysql
		_validateMysqlExclusive: true & !_hasExternal & !_hasPostgresql & !_hasCloudnativePG
	}
	if database.mode == "cloudnativepg" {
		_validateCnpgRequired:  true & _hasCloudnativePG
		_validateCnpgExclusive: true & !_hasExternal & !_hasPostgresql & !_hasMysql
	}

	// Gateway API validations.
	if gateway.enabled {
		_validateGatewayParentRefs: true & (len(gateway.parentRefs) > 0)
	}
	if gateway.tcpRoute.enabled {
		_validateTcpRouteParentRefs: true & (len(gateway.tcpRoute.parentRefs) > 0)
	}
	if gateway.backendTLSPolicy.enabled {
		_validateBackendTlsValidation: true & (len(gateway.backendTLSPolicy.validation) > 0)
	}
	if gateway.clientSettingsPolicy.enabled {
		_validateClientSettingsBody: true & (len(gateway.clientSettingsPolicy.body) > 0)
	}

	// GPG Secret validation.
	if gitea.gpg.enabled && !gitea.gpg.existingSecret.enabled {
		_validateGpgPrivateKey: true & (gitea.gpg.privateKey != "")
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

	// #GiteaLdap defines an LDAP authentication source (mirrors helm-gitea gitea.ldap).
	#GiteaLdap: {
		name!:                  string & !=""
		existingSecret:         *"" | string
		securityProtocol:       *"ldaps" | "unencrypted" | "starttls"
		host!:                  string & !=""
		port:                   *636 | int & >0 & <=65535
		userSearchBase!:        string & !=""
		userFilter!:            string & !=""
		adminFilter?:           string
		emailAttribute!:        string & !=""
		bindDn:                 *"" | string
		bindPassword:           *"" | string
		usernameAttribute?:     string
		publicSSHKeyAttribute?: string
		notActive:              *false | bool
		skipTlsVerify:          *false | bool
		allowDeactivateAll:     *false | bool
		synchronizeUsers:       *false | bool
		attributesInBind:       *false | bool
	}

	// #GiteaOauth defines an OAuth2/OIDC authentication source (mirrors helm-gitea gitea.oauth).
	#GiteaOauth: {
		name!:             string & !=""
		provider!:         string & !=""
		key?:              string
		secret?:           string
		existingSecret:    *"" | string
		autoDiscoverUrl?:  string
		useCustomUrls?:    bool
		customAuthUrl?:    string
		customTokenUrl?:   string
		customProfileUrl?: string
		customEmailUrl?:   string
		iconUrl?:          string
		scopes?:           string
		groupClaimName?:   string
		adminGroup?:       string
		restrictedGroup?:  string
		groupTeamMap?:     string
		skipLocalTwoFa?:   bool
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

	// Effective database mode: external | cloudnativepg | postgresql | mysql | sqlite
	#databaseMode: string
	if database.mode != "auto" {
		#databaseMode: database.mode
	}
	if database.mode == "auto" {
		if _hasExternal {
			#databaseMode: "external"
		}
		if !_hasExternal && _hasCloudnativePG {
			#databaseMode: "cloudnativepg"
		}
		if !_hasExternal && !_hasCloudnativePG && _hasPostgresql {
			#databaseMode: "postgresql"
		}
		if !_hasExternal && !_hasCloudnativePG && !_hasPostgresql && _hasMysql {
			#databaseMode: "mysql"
		}
		if !_hasExternal && !_hasCloudnativePG && !_hasPostgresql && !_hasMysql {
			#databaseMode: "sqlite"
		}
	}

	// Database vendor: postgres | mysql | sqlite3
	#databaseVendor: string
	if #databaseMode == "external" {
		#databaseVendor: database.external.vendor
	}
	if #databaseMode == "postgresql" || #databaseMode == "cloudnativepg" {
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
	if #databaseMode == "cloudnativepg" {
		#databaseHost: "\(#fullname)-cloudnativepg-rw.\(metadata.namespace).svc.\(clusterDomain)"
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
	if #databaseMode == "postgresql" || #databaseMode == "cloudnativepg" {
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
	if #databaseMode == "cloudnativepg" {
		#databaseName: cloudnativePG.credentials.database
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
	if #databaseMode == "cloudnativepg" {
		#databaseUsername: cloudnativePG.credentials.username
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
	if #databaseMode == "cloudnativepg" {
		#databasePasswordValue: cloudnativePG.credentials.new.password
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

	// CloudNativePG credentials Secret name
	#cloudnativePGSecretName: string
	if cloudnativePG.credentials.existingSecret.enabled && cloudnativePG.credentials.existingSecret.secretName != "" {
		#cloudnativePGSecretName: cloudnativePG.credentials.existingSecret.secretName
	}
	if !(cloudnativePG.credentials.existingSecret.enabled && cloudnativePG.credentials.existingSecret.secretName != "") {
		#cloudnativePGSecretName: "\(#fullname)-cloudnativepg"
	}

	// Database secret name and key
	#databaseSecretName: string
	if #databaseMode == "external" && database.external.existingSecret != "" {
		#databaseSecretName: database.external.existingSecret
	}
	if #databaseMode == "cloudnativepg" {
		#databaseSecretName: #cloudnativePGSecretName
	}
	if #databaseMode != "cloudnativepg" && !(#databaseMode == "external" && database.external.existingSecret != "") {
		#databaseSecretName: "\(#fullname)-database"
	}

	#databaseSecretKey: string
	if #databaseMode == "external" && database.external.existingSecret != "" {
		#databaseSecretKey: database.external.existingSecretPasswordKey
	}
	if #databaseMode == "cloudnativepg" {
		if cloudnativePG.credentials.existingSecret.enabled {
			#databaseSecretKey: cloudnativePG.credentials.existingSecret.passwordKey
		}
		if !cloudnativePG.credentials.existingSecret.enabled {
			#databaseSecretKey: "password"
		}
	}
	if #databaseMode != "cloudnativepg" && !(#databaseMode == "external" && database.external.existingSecret != "") {
		#databaseSecretKey: "database-password"
	}

	// Valkey connection string (mirrors helm-gitea valkey.dns)
	#valkeyConnStr: string
	if valkey.enabled && valkey.auth.enabled {
		#valkeyConnStr: "redis://:\(valkey.auth.aclUsers.default.password)@\(metadata.name)-valkey.\(metadata.namespace).svc.\(clusterDomain):\(valkey.service.port)/0?pool_size=100&idle_timeout=180s&"
	}
	if valkey.enabled && !valkey.auth.enabled {
		#valkeyConnStr: "redis://\(metadata.name)-valkey.\(metadata.namespace).svc.\(clusterDomain):\(valkey.service.port)/0?pool_size=100&idle_timeout=180s&"
	}
	if !valkey.enabled {
		#valkeyConnStr: ""
	}

	// GPG Secret name
	#gpgSecretName: string
	if gitea.gpg.existingSecret.enabled && gitea.gpg.existingSecret.secretName != "" {
		#gpgSecretName: gitea.gpg.existingSecret.secretName
	}
	if !(gitea.gpg.existingSecret.enabled && gitea.gpg.existingSecret.secretName != "") {
		#gpgSecretName: "\(#fullname)-gpg"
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

		if config.#databaseMode != "sqlite" && config.#databaseMode != "cloudnativepg" && !(config.#databaseMode == "external" && config.database.external.existingSecret != "") {
			databaseSecret: #DatabaseSecret & {#config: config}
		}

		if config.admin.username != "" && config.admin.existingSecret == "" {
			adminSecret: #AdminSecret & {#config: config}
		}

		if config.gitea.gpg.enabled && !config.gitea.gpg.existingSecret.enabled {
			gpgSecret: #GpgSecret & {#config: config}
		}

		if len(config.gitea.ldap) > 0 || len(config.gitea.oauth) > 0 {
			initSecret: #InitSecret & {#config: config}
		}

		if config.gitea.metrics.enabled && config.gitea.metrics.serviceMonitor.enabled && config.gitea.metrics.token != "" {
			metricsSecret: #MetricsSecret & {#config: config}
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

		if config.podDisruptionBudget.enabled {
			pdb: #PodDisruptionBudget & {#config: config}
		}

		if config.gitea.metrics.enabled && config.gitea.metrics.serviceMonitor.enabled {
			serviceMonitor: #ServiceMonitor & {#config: config}
		}

		if config.gateway.enabled {
			httpRoute: #HTTPRoute & {#config: config}
		}

		if config.gateway.tcpRoute.enabled {
			tcpRoute: #TCPRoute & {#config: config}
		}

		if config.gateway.backendTLSPolicy.enabled {
			backendTLSPolicy: #BackendTLSPolicy & {#config: config}
		}

		if config.gateway.clientSettingsPolicy.enabled {
			clientSettingsPolicy: #ClientSettingsPolicy & {#config: config}
		}

		if config.externalSecrets.enabled {
			externalSecret: #ExternalSecret & {#config: config}
		}

		if config.backup.enabled {
			backupCm:      #BackupConfigMap & {#config: config}
			backupCronJob: #BackupCronJob & {#config: config}
		}

		if config.cloudnativePG.enabled {
			if !config.cloudnativePG.credentials.existingSecret.enabled {
				cnpgSecret: #CloudNativePGSecret & {#config: config}
			}
			cnpgCluster: #CloudNativePGCluster & {#config: config}
		}

		if config.valkey.enabled {
			if config.valkey.auth.enabled {
				valkeyAuthSecret: #ValkeyAuthSecret & {#config: config}
			}
			valkeyHeadlessSvc: #ValkeyHeadlessService & {#config: config}
			valkeySvc:         #ValkeyService & {#config: config}
			valkeySts:         #ValkeyStatefulSet & {#config: config}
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
