package templates

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/yaml"
	"strings"

	corev1 "k8s.io/api/core/v1"
	policyv1 "k8s.io/api/policy/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the Forgejo Timoni module.
#Config: {
	// The kubeVersion is injected at runtime by Timoni.
	kubeVersion!: string
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.20.0"}

	// The moduleVersion is injected at runtime by Timoni.
	moduleVersion!: string

	// Common Kubernetes metadata injected by Timoni.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels: timoniv1.#Labels
	metadata: annotations?: timoniv1.#Annotations

	// Label selector for Deployments, Services, PDB, and ServiceMonitor.
	selector: timoniv1.#Selector & {#Name: metadata.name}

	// Global settings
	global: {
		imageRegistry:    *"" | string
		imagePullSecrets: *[] | [...string]
		storageClass:     *"" | string
		hostAliases:      *[] | [...corev1.#HostAlias]
	}

	// Optional namespace override.
	namespaceOverride: *"" | string

	// Optional name overrides.
	nameOverride:     *"" | string
	fullnameOverride: *"" | string

	// Kubernetes cluster domain.
	clusterDomain: *"cluster.local" | string

	// Deployment update strategy.
	// Do not use RollingUpdate with RWO storage.
	strategy: {
		type: *"Recreate" | "RollingUpdate"
		rollingUpdate: {
			maxSurge:       *"100%" | string | int
			maxUnavailable: *0 | string | int
		}
	}

	// Forgejo container image settings.
	// Upstream defaults are set in images.cue.
	image: {
		registry:     *"code.forgejo.org" | string
		repository:   *"forgejo/forgejo" | string
		tag:          *"15.0.12" | string
		digest:       *"" | string
		pullPolicy:   *"IfNotPresent" | "Always" | "Never"
		rootless:     *true | bool
		fullOverride: *"" | string
		reference:    string
		let _reg = [if global.imageRegistry != "" {global.imageRegistry}, registry][0]
		let _sfx = [if rootless && !strings.HasSuffix(tag, "-rootless") {"-rootless"}, ""][0]
		let _dig = [if digest != "" {"@\(digest)"}, ""][0]
		if fullOverride != "" {
			reference: fullOverride
		}
		if fullOverride == "" && _reg != "" {
			reference: "\(_reg)/\(repository):\(tag)\(_sfx)\(_dig)"
		}
		if fullOverride == "" && _reg == "" {
			reference: "\(repository):\(tag)\(_sfx)\(_dig)"
		}
	}

	// Image pull secrets for the pod.
	imagePullSecrets: *[] | [...corev1.#LocalObjectReference]

	// Security contexts.
	podSecurityContext: corev1.#PodSecurityContext & {
		fsGroup: *1000 | int
	}
	containerSecurityContext: corev1.#SecurityContext
	// Deprecated: use containerSecurityContext instead.
	securityContext: corev1.#SecurityContext

	// Optional PodDisruptionBudget spec (minAvailable / maxUnavailable).
	podDisruptionBudget?: policyv1.#PodDisruptionBudgetSpec

	// Services for HTTP and SSH traffic.
	service: {
		http: {
			type:                     *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
			port:                     *3000 | int & >0 & <=65535
			clusterIP:                *"" | string
			loadBalancerIP:           *"" | string
			nodePort:                 *0 | int & (0 | (>=30000 & <=32767))
			externalTrafficPolicy:    *"" | "" | "Cluster" | "Local"
			externalIPs:              *[] | [...string]
			ipFamilyPolicy:           *"" | "" | "SingleStack" | "PreferDualStack" | "RequireDualStack"
			ipFamilies:               *[] | [..."IPv4" | "IPv6"]
			loadBalancerSourceRanges: *[] | [...string]
			annotations:              *{} | timoniv1.#Annotations
			labels:                   *{} | timoniv1.#Labels
			loadBalancerClass:        *"" | string
			extraPorts:               *[] | [...corev1.#ServicePort]
		}
		ssh: {
			type:                     *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
			port:                     *22 | int & >0 & <=65535
			clusterIP:                *"" | string
			loadBalancerIP:           *"" | string
			nodePort:                 *0 | int & (0 | (>=30000 & <=32767))
			externalTrafficPolicy:    *"" | "" | "Cluster" | "Local"
			externalIPs:              *[] | [...string]
			ipFamilyPolicy:           *"" | "" | "SingleStack" | "PreferDualStack" | "RequireDualStack"
			ipFamilies:               *[] | [..."IPv4" | "IPv6"]
			hostPort:                 *0 | int & >=0 & <=65535
			loadBalancerSourceRanges: *[] | [...string]
			annotations:              *{} | timoniv1.#Annotations
			labels:                   *{} | timoniv1.#Labels
			loadBalancerClass:        *"" | string
		}
	}

	// Gateway API HTTPRoute configuration.
	httpRoute: {
		enabled:     *false | bool
		annotations: *{} | timoniv1.#Annotations
		parentRefs:  *[] | [...{...}]
		hostnames:   *[] | [...string]
		matches: {
			path: {
				type:  *"PathPrefix" | "Exact" | "RegularExpression"
				value: *"/" | string
			}
			timeouts: *{} | {[string]: string}
		}
		filters:   *[] | [...{...}]
		port:      *service.http.port | int & >0 & <=65535
		terminate: *true | bool
	}

	// Gateway API TCPRoute configuration for SSH traffic.
	tcpRoute: {
		enabled:     *false | bool
		annotations: *{} | timoniv1.#Annotations
		parentRefs:  *[] | [...{...}]
		port:        *service.ssh.port | int & >0 & <=65535
	}

	// OpenShift Route configuration.
	route: {
		enabled:         *false | bool
		annotations:     *{} | timoniv1.#Annotations
		host:            *"" | string
		wildcardPolicy?: "Subdomain" | "None"
		tls: {
			termination:                   *"edge" | "passthrough" | "reencrypt"
			insecureEdgeTerminationPolicy: *"Redirect" | "Allow" | "None"
			existingSecret:                *"" | string
			certificate:                   *"" | string
			privateKey:                    *"" | string
			caCertificate:                 *"" | string
			destinationCACertificate:      *"" | string
		}
	}

	// Main container resources.
	resources: corev1.#ResourceRequirements

	// Pod scheduling & runtime configuration.
	schedulerName:             *"" | string
	nodeSelector:              *{} | {[string]: string}
	tolerations:               *[] | [...corev1.#Toleration]
	affinity?:                 corev1.#Affinity
	topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]
	dnsPolicy:                 *"" | string
	dnsConfig?:                corev1.#PodDNSConfig
	priorityClassName:         *"" | string

	// Deployment-specific configuration.
	deployment: {
		env:                           *[] | [...corev1.#EnvVar]
		terminationGracePeriodSeconds: *60 | int & >=0
		labels:                        *{} | timoniv1.#Labels
		annotations:                   *{} | timoniv1.#Annotations
	}

	// Number of replicas (keep 1 unless configured for HA with RWX storage).
	replicaCount: *1 | int & >=0

	// ServiceAccount settings.
	serviceAccount: {
		create:                       *true | bool
		name:                         *"" | string
		automountServiceAccountToken: *false | bool
		imagePullSecrets:             *[] | [...corev1.#LocalObjectReference]
		annotations:                  *{} | timoniv1.#Annotations
		labels:                       *{} | timoniv1.#Labels
	}

	// Persistence (PVC) settings.
	persistence: {
		enabled:     *true | bool
		create:      *true | bool
		mount:       *true | bool
		claimName:   *"gitea-shared-storage" | string
		size:        *"10Gi" | string
		accessModes:  *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode]
		labels:       *{} | timoniv1.#Labels
		storageClass: *global.storageClass | string
		subPath:      *"" | string
		volumeName:   *"" | string
		annotations: *{"helm.sh/resource-policy": "keep"} | timoniv1.#Annotations
	}

	// Extra containers, volumes, and volume mounts.
	extraContainers:            *[] | [...corev1.#Container]
	extraVolumes:               *[] | [...corev1.#Volume]
	extraContainerVolumeMounts: *[] | [...corev1.#VolumeMount]
	extraInitVolumeMounts:      *[] | [...corev1.#VolumeMount]
	// Deprecated: split into extraContainerVolumeMounts and extraInitVolumeMounts.
	extraVolumeMounts: *[] | [...corev1.#VolumeMount]

	// Init container settings.
	initPreScript: *"" | string
	initContainers: {
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | timoniv1.#CPUQuantity
				memory: *"128Mi" | timoniv1.#MemoryQuantity
			}
		}
	}

	// Commit/action signing configuration.
	signing: {
		enabled:        *false | bool
		gpgHome:        *"/data/git/.gnupg" | string
		privateKey:     *"" | string
		existingSecret: *"" | string
		ssh: {
			privateKey:     *"" | string
			existingSecret: *"" | string
		}
	}

	// Forgejo (gitea) application settings.
	gitea: {
		admin: {
			existingSecret: *"" | string
			username:       *"gitea_admin" | string
			password:       *strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/admin")), 0, 30) | string
			email:          *"gitea@local.domain" | string
			passwordMode:   *"keepUpdated" | "initialOnlyNoReset" | "initialOnlyRequireReset"
		}

		metrics: {
			enabled: *false | bool
			serviceMonitor: {
				enabled:          *false | bool
				namespace:        *"" | string
				additionalLabels: *{} | timoniv1.#Labels
			}
		}

		ldap: *[] | [...{
			name:           string
			existingSecret: *"" | string
			bindDn?:        string
			bindPassword?:  string
			[string]:       string | int | bool
		}]

		oauth: *[] | [...{
			name:           string
			provider:       string
			existingSecret: *"" | string
			key?:           string
			secret?:        string
			[string]:       string | int | bool
		}]

		additionalConfigSources:  *[] | [...corev1.#VolumeSource]
		additionalConfigFromEnvs: *[] | [...corev1.#EnvVar]
		podAnnotations:           *{} | timoniv1.#Annotations

		ssh: {
			logLevel: *"INFO" | string
		}

		// app.ini configuration overrides.
		// Top-level keys map to the DEFAULT section; nested maps map to [section] blocks.
		config: {
			APP_NAME:                *"Forgejo: Beyond coding. We forge." | string
			RUN_MODE:                *"prod" | string
			RUN_USER?:               string
			APP_SLOGAN?:             string
			APP_DISPLAY_NAME_FORMAT?: string

			server: {
				HTTP_PORT:       *service.http.port | int | string
				PROTOCOL:        *"http" | string
				DOMAIN:          string
				ROOT_URL:        string
				SSH_DOMAIN:      *DOMAIN | string
				SSH_PORT:        *service.ssh.port | int | string
				SSH_LISTEN_PORT: int | string
				if httpRoute.enabled && len(httpRoute.hostnames) > 0 {
					DOMAIN: *httpRoute.hostnames[0] | string
				}
				if !(httpRoute.enabled && len(httpRoute.hostnames) > 0) {
					DOMAIN: *"\(metadata.name)-http.\(metadata.namespace).svc.\(clusterDomain)" | string
				}
				if httpRoute.enabled && httpRoute.terminate {
					ROOT_URL: *"https://\(DOMAIN)" | string
				}
				if !(httpRoute.enabled && httpRoute.terminate) {
					ROOT_URL: *"\(PROTOCOL)://\(DOMAIN)" | string
				}
				if image.rootless {
					SSH_LISTEN_PORT:  *2222 | int | string
					START_SSH_SERVER: *true | bool | string
				}
				if !image.rootless {
					SSH_LISTEN_PORT: *SSH_PORT | int | string
				}
				APP_DATA_PATH: *"/data" | string
				ENABLE_PPROF:  *false | bool
				[string]:      string | int | float | bool
			}

			database: {
				if cnpg.main.enabled {
					DB_TYPE: *"postgres" | "sqlite3" | "postgres" | "mysql" | "mssql"
					HOST:    *"\(metadata.name)-cnpg-main-rw.\(metadata.namespace).svc.\(clusterDomain):5432" | string
					NAME:    *cnpg.main.database | string
					USER:    *cnpg.main.user | string
				}
				if postgresql.enabled {
					DB_TYPE: *"postgres" | "sqlite3" | "postgres" | "mysql" | "mssql"
					HOST:    *"\(metadata.name)-postgresql.\(metadata.namespace).svc.\(clusterDomain):5432" | string
					NAME:    *postgresql.auth.database | string
					USER:    *postgresql.auth.username | string
				}
				if !cnpg.main.enabled && !postgresql.enabled {
					DB_TYPE: *"sqlite3" | "postgres" | "mysql" | "mssql"
				}
				HOST?:     string
				NAME?:     string
				USER?:     string
				PASSWD?:   string
				SCHEMA?:   string
				SSL_MODE?: string
				[string]:  string | int | float | bool
			}

			repository: {
				ROOT:     *"/data/git/gitea-repositories" | string
				[string]: string | int | float | bool
			}

			security: {
				INSTALL_LOCK: *true | bool | string
				[string]:     string | int | float | bool
			}

			metrics: {
				ENABLED:  *gitea.metrics.enabled | bool
				[string]: string | int | float | bool
			}

			session: {
				if redis.enabled {
					PROVIDER: *"redis" | string
					if redis.auth.enabled && redis.auth.existingSecret == "" {
						PROVIDER_CONFIG: *"redis://:\(redis.auth.password)@\(metadata.name)-redis.\(metadata.namespace).svc.\(clusterDomain):6379/2" | string
					}
					if !redis.auth.enabled || redis.auth.existingSecret != "" {
						PROVIDER_CONFIG: *"redis://\(metadata.name)-redis.\(metadata.namespace).svc.\(clusterDomain):6379/2" | string
					}
				}
				if !redis.enabled {
					PROVIDER:        *"memory" | string
					PROVIDER_CONFIG: *"" | string
				}
				[string]: string | int | float | bool
			}

			queue: {
				if redis.enabled {
					TYPE: *"redis" | string
					if redis.auth.enabled && redis.auth.existingSecret == "" {
						CONN_STR: *"redis://:\(redis.auth.password)@\(metadata.name)-redis.\(metadata.namespace).svc.\(clusterDomain):6379/0" | string
					}
					if !redis.auth.enabled || redis.auth.existingSecret != "" {
						CONN_STR: *"redis://\(metadata.name)-redis.\(metadata.namespace).svc.\(clusterDomain):6379/0" | string
					}
				}
				if !redis.enabled {
					TYPE:     *"level" | string
					CONN_STR: *"" | string
				}
				[string]: string | int | float | bool
			}

			cache: {
				if redis.enabled {
					ENABLED: *true | bool
					ADAPTER: *"redis" | string
					if redis.auth.enabled && redis.auth.existingSecret == "" {
						HOST: *"redis://:\(redis.auth.password)@\(metadata.name)-redis.\(metadata.namespace).svc.\(clusterDomain):6379/1" | string
					}
					if !redis.auth.enabled || redis.auth.existingSecret != "" {
						HOST: *"redis://\(metadata.name)-redis.\(metadata.namespace).svc.\(clusterDomain):6379/1" | string
					}
				}
				if !redis.enabled {
					ENABLED?: bool
					ADAPTER:  *"memory" | string
					HOST:     *"" | string
				}
				[string]: string | int | float | bool
			}

			indexer: {
				[string]: string | int | float | bool
			}

			[string]: (string | int | float | bool) | {[string]: string | int | float | bool}
		}

		livenessProbe: {
			enabled: *true | bool
			tcpSocket?: {
				port: *"http" | string | int
			}
			httpGet?:             corev1.#HTTPGetAction
			exec?:                corev1.#ExecAction
			initialDelaySeconds:  *200 | int
			timeoutSeconds:       *1 | int
			periodSeconds:        *10 | int
			successThreshold:     *1 | int
			failureThreshold:     *10 | int
		}
		// Default tcpSocket when neither httpGet nor exec is specified.
		if gitea.livenessProbe.httpGet == _|_ && gitea.livenessProbe.exec == _|_ {
			livenessProbe: tcpSocket: port: *"http" | string | int
		}

		readinessProbe: {
			enabled: *true | bool
			httpGet?: {
				path: *"/api/healthz" | string
				port: *"http" | string | int
			}
			tcpSocket?:          corev1.#TCPSocketAction
			exec?:               corev1.#ExecAction
			initialDelaySeconds: *5 | int
			timeoutSeconds:      *1 | int
			periodSeconds:       *10 | int
			successThreshold:    *1 | int
			failureThreshold:    *3 | int
		}
		if gitea.readinessProbe.tcpSocket == _|_ && gitea.readinessProbe.exec == _|_ {
			readinessProbe: httpGet: {
				path: *"/api/healthz" | string
				port: *"http" | string | int
			}
		}

		startupProbe: {
			enabled: *false | bool
			tcpSocket?: {
				port: *"http" | string | int
			}
			httpGet?:            corev1.#HTTPGetAction
			exec?:               corev1.#ExecAction
			initialDelaySeconds: *60 | int
			timeoutSeconds:      *1 | int
			periodSeconds:       *10 | int
			successThreshold:    *1 | int
			failureThreshold:    *10 | int
		}
		if gitea.startupProbe.httpGet == _|_ && gitea.startupProbe.exec == _|_ {
			startupProbe: tcpSocket: port: *"http" | string | int
		}
	}

	// Bundled CloudNativePG Cluster (optional, requires CNPG operator).
	cnpg: main: {
		enabled:      *false | bool
		user:         *"forgejo" | string
		database:     *"forgejo" | string
		password:     *strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/cnpg")), 0, 30) | string
		instances:    *1 | int & >0
		storage:      *"10Gi" | string
		walStorage:   *storage | string
		storageClass: *global.storageClass | string
		image: timoniv1.#Image & {
			repository: *"ghcr.io/cloudnative-pg/postgresql" | string
			tag:        *"17.2" | string
			digest:     *"" | string
		}
		securityContext: {
			container: {
				runAsUser:  *26 | int
				runAsGroup: *26 | int
			}
		}
		postgresUID: *securityContext.container.runAsUser | int
		postgresGID: *securityContext.container.runAsGroup | int
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | timoniv1.#CPUQuantity
				memory: *"256Mi" | timoniv1.#MemoryQuantity
			}
			limits: {
				cpu:    *"1000m" | timoniv1.#CPUQuantity
				memory: *"1Gi" | timoniv1.#MemoryQuantity
			}
		}
	}

	// Bundled standalone PostgreSQL StatefulSet (optional, no operator required).
	postgresql: {
		enabled: *false | bool
		image: {
			repository: *"docker.io/library/postgres" | string
			tag:        *"17-alpine" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		auth: {
			database:                  *"forgejo" | string
			username:                  *"forgejo" | string
			password:                  *strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/postgresql")), 0, 30) | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"POSTGRES_PASSWORD" | string
		}
		persistence: {
			enabled:      *true | bool
			size:         *"10Gi" | string
			storageClass: *global.storageClass | string
			accessModes:  *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode]
		}
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | timoniv1.#CPUQuantity
				memory: *"256Mi" | timoniv1.#MemoryQuantity
			}
			limits: {
				cpu:    *"1000m" | timoniv1.#CPUQuantity
				memory: *"1Gi" | timoniv1.#MemoryQuantity
			}
		}
	}

	// Bundled standalone Valkey/Redis StatefulSet (optional).
	redis: {
		enabled: *false | bool
		image: {
			repository: *"docker.io/valkey/valkey" | string
			tag:        *"8.1-alpine" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		auth: {
			enabled:                   *true | bool
			password:                  *strings.SliceRunes(hex.Encode(sha256.Sum256("\(metadata.namespace)/\(metadata.name)/redis")), 0, 30) | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"redis-password" | string
		}
		persistence: {
			enabled:      *true | bool
			size:         *"2Gi" | string
			storageClass: *global.storageClass | string
			accessModes:  *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode]
		}
		args: *["--maxmemory", "256mb", "--maxmemory-policy", "allkeys-lru"] | [...string]
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | timoniv1.#CPUQuantity
				memory: *"128Mi" | timoniv1.#MemoryQuantity
			}
			limits: {
				cpu:    *"500m" | timoniv1.#CPUQuantity
				memory: *"512Mi" | timoniv1.#MemoryQuantity
			}
		}
	}

	// Test Job settings.
	test: {
		enabled: *false | bool
		image: {
			name: *"busybox" | string
			tag:  *"latest" | string
		}
	}

	// Extra Kubernetes manifests to deploy alongside the module.
	extraDeploy: *[] | [...{
		apiVersion: string
		kind:       string
		metadata: {
			name: string
			...
		}
		...
	}]
}

// Instance takes the config values and outputs all Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}

		inlineConfigSecret: #InlineConfigSecret & {#config: config}
		configSecret:       #ConfigSecret & {#config: config}
		initSecret:         #InitSecret & {#config: config}

		if config.gitea.admin.existingSecret == "" && config.gitea.admin.username != "" {
			adminSecret: #AdminSecret & {#config: config}
		}

		if config.signing.enabled && config.signing.privateKey != "" && config.signing.existingSecret == "" {
			gpgSecret: #GPGSecret & {#config: config}
		}

		if config.signing.enabled && config.signing.ssh.privateKey != "" && config.signing.ssh.existingSecret == "" {
			sshSigningSecret: #SSHSigningSecret & {#config: config}
		}

		if config.persistence.enabled && config.persistence.create {
			pvc: #PersistentVolumeClaim & {#config: config}
		}

		if config.cnpg.main.enabled {
			cnpgUrlsSecret: #CnpgUrlsSecret & {#config: config}
			cnpgUserSecret: #CnpgUserSecret & {#config: config}
			cnpgCluster:    #CnpgCluster & {#config: config}
		}

		if config.postgresql.enabled {
			if config.postgresql.auth.existingSecret == "" {
				postgresqlSecret: #PostgreSQLSecret & {#config: config}
			}
			postgresqlSvc:         #PostgreSQLService & {#config: config}
			postgresqlHeadlessSvc: #PostgreSQLHeadlessService & {#config: config}
			postgresqlSts:         #PostgreSQLStatefulSet & {#config: config}
		}

		if config.redis.enabled {
			if config.redis.auth.enabled && config.redis.auth.existingSecret == "" {
				redisSecret: #RedisSecret & {#config: config}
			}
			redisSvc:         #RedisService & {#config: config}
			redisHeadlessSvc: #RedisHeadlessService & {#config: config}
			redisSts:         #RedisStatefulSet & {#config: config}
		}

		httpSvc: #HTTPService & {#config: config}
		sshSvc:  #SSHService & {#config: config}

		deploy: #Deployment & {
			#config:         config
			#configChecksum: hex.Encode(sha256.Sum256(yaml.Marshal([objects.inlineConfigSecret, objects.configSecret])))
		}

		if config.podDisruptionBudget != _|_ {
			pdb: #PodDisruptionBudget & {#config: config}
		}

		if config.httpRoute.enabled {
			httpRoute: #HTTPRoute & {#config: config}
		}

		if config.tcpRoute.enabled {
			tcpRoute: #TCPRoute & {#config: config}
		}

		if config.route.enabled {
			route: #Route & {#config: config}
		}

		if config.gitea.metrics.serviceMonitor.enabled {
			serviceMonitor: #ServiceMonitor & {#config: config}
		}

		for idx, obj in config.extraDeploy {
			"extra-\(idx)": obj
		}
	}

	tests: {
		"test-http-connection": #TestJob & {#config: config}
	}
}
