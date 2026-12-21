package templates

import (
	"strings"

	appsv1 "k8s.io/api/apps/v1"
	autoscalingv2 "k8s.io/api/autoscaling/v2"
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the Authentik Instance values.
#Config: {
	// The kubeVersion is set at apply-time via timoni.cue.
	kubeVersion!: string
	// Minimum supported Kubernetes version.
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.20.0"}

	// The moduleVersion is set from the user-supplied module version.
	moduleVersion!: string

	// The Kubernetes metadata common to all resources.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels:       timoniv1.#Labels
	metadata: annotations?: timoniv1.#Annotations

	// The selector allows adding label selectors to Deployments and Services.
	selector: timoniv1.#Selector & {#Name: metadata.name}

	// Name overrides.
	nameOverride:        *"" | string
	fullnameOverride:    *"" | string
	kubeVersionOverride: *"" | string

	// Globally shared configuration for authentik components.
	global: {
		security: {
			allowInsecureImages: *true | bool
		}
		nameOverride:      *"" | string
		fullnameOverride:  *"" | string
		namespaceOverride: *"" | string
		additionalLabels: *{[string]: string} | {[string]: string}
		revisionHistoryLimit: *3 | int & >=0
		image!:               timoniv1.#Image
		imagePullSecrets: *[] | [...corev1.#LocalObjectReference]
		deploymentAnnotations: *{[string]: string} | {[string]: string}
		podAnnotations: *{[string]: string} | {[string]: string}
		secretAnnotations: *{[string]: string} | {[string]: string}
		podLabels: *{[string]: string} | {[string]: string}
		addPrometheusAnnotations: *false | bool
		securityContext: *{} | corev1.#PodSecurityContext
		hostAliases: *[] | [...corev1.#HostAlias]
		priorityClassName: *"" | string
		nodeSelector: *{[string]: string} | {[string]: string}
		tolerations: *[] | [...corev1.#Toleration]
		affinity: {
			podAntiAffinity: *"soft" | "hard" | "none"
			nodeAffinity: {
				type: *"hard" | "soft" | "none"
				matchExpressions: *[] | [...corev1.#NodeSelectorRequirement]
			}
		}
		topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]
		deploymentStrategy: *{} | {
			type?:          "Recreate" | "RollingUpdate"
			rollingUpdate?: appsv1.#RollingUpdateDeployment
		}
		env: *[] | [...corev1.#EnvVar]
		envFrom: *[] | [...corev1.#EnvFromSource]
		volumeMounts: *[] | [...corev1.#VolumeMount]
		volumes: *[] | [...corev1.#Volume]
	}

	// Authentik configuration written to the Secret as AUTHENTIK_* environment variables.
	authentik: {
		enabled:    *true | bool
		log_level:  *"info" | string
		secret_key: *"" | string
		existingSecret: {
			secretName: *"" | string
		}
		events: {
			context_processors: {
				geoip: *"/geoip/dbip-city-lite.mmdb" | string
				asn:   *"/geoip/dbip-asn-lite.mmdb" | string
				...
			}
			...
		}
		web: {
			path: *"/" | string
			...
		}
		email: {
			host:     *"" | string
			port:     *587 | int & >0 & <=65535
			username: *"" | string
			password: *"" | string
			use_tls:  *false | bool
			use_ssl:  *false | bool
			timeout:  *30 | int & >0
			from:     *"" | string
			...
		}
		outposts: {
			container_image_base: *"ghcr.io/goauthentik/%(type)s:%(version)s" | string
			...
		}
		error_reporting: {
			enabled:     *false | bool
			environment: *"k8s" | string
			send_pii:    *false | bool
			...
		}
		postgresql: {
			host:     *"\(metadata.name)-postgresql" | string
			name:     *"authentik" | string
			user:     *"authentik" | string
			password: *"" | string
			port:     *5432 | int & >0 & <=65535
			...
		}
		...
	}

	// Blueprints mounted into the worker pods.
	blueprints: {
		configMaps: *[] | [...string]
		secrets: *[] | [...string]
	}

	// Authentik server configuration.
	server: {
		enabled:  *true | bool
		name:     *"server" | string
		replicas: *1 | int & >=0
		autoscaling: {
			enabled:                           *false | bool
			annotations?:                      timoniv1.#Annotations
			minReplicas:                       *1 | int & >=1
			maxReplicas:                       *5 | int & >=1
			targetCPUUtilizationPercentage:    *50 | null | int & >0 & <=100
			targetMemoryUtilizationPercentage: *null | int & >0 & <=100
			behavior: *{} | autoscalingv2.#HorizontalPodAutoscalerBehavior
			metrics: *[] | [...autoscalingv2.#MetricSpec]
		}
		pdb: {
			enabled: *false | bool
			labels: *{[string]: string} | {[string]: string}
			annotations: *{[string]: string} | {[string]: string}
			minAvailable:   *"" | int | string
			maxUnavailable: *"" | int | string
		}
		image: {
			repository: *"" | string
			tag:        *"" | string & strings.MaxRunes(128)
			digest:     *"" | string
			pullPolicy: *"" | "IfNotPresent" | "Always" | "Never"
		}
		imagePullSecrets: *[] | [...corev1.#LocalObjectReference]
		env: *[] | [...corev1.#EnvVar]
		envFrom: *[] | [...corev1.#EnvFromSource]
		lifecycle: *{} | corev1.#Lifecycle
		extraContainers: *[] | [...corev1.#Container]
		initContainers: *[] | [...corev1.#Container]
		volumeMounts: *[] | [...corev1.#VolumeMount]
		volumes: *[] | [...corev1.#Volume]
		deploymentAnnotations: *{[string]: string} | {[string]: string}
		podAnnotations: *{[string]: string} | {[string]: string}
		podLabels: *{[string]: string} | {[string]: string}
		resources: *{} | corev1.#ResourceRequirements
		containerPorts: {
			http:    *9000 | int & >0 & <=65535
			https:   *9443 | int & >0 & <=65535
			metrics: *9300 | int & >0 & <=65535
		}
		hostNetwork: *false | bool
		dnsConfig: *{} | corev1.#PodDNSConfig
		dnsPolicy:                    *"" | string
		serviceAccountName:           *null | string
		automountServiceAccountToken: *false | null | bool
		securityContext: *{} | corev1.#PodSecurityContext
		containerSecurityContext: *{} | corev1.#SecurityContext
		livenessProbe: *{
			failureThreshold:    3
			initialDelaySeconds: 5
			periodSeconds:       10
			successThreshold:    1
			timeoutSeconds:      3
			httpGet: {
				path: "\(authentik.web.path)-/health/live/"
				port: "http"
			}
		} | null | corev1.#Probe
		readinessProbe: *{
			failureThreshold:    3
			initialDelaySeconds: 5
			periodSeconds:       10
			successThreshold:    1
			timeoutSeconds:      3
			httpGet: {
				path: "\(authentik.web.path)-/health/ready/"
				port: "http"
			}
		} | null | corev1.#Probe
		startupProbe: *{
			failureThreshold:    60
			initialDelaySeconds: 5
			periodSeconds:       10
			successThreshold:    1
			timeoutSeconds:      3
			httpGet: {
				path: "\(authentik.web.path)-/health/live/"
				port: "http"
			}
		} | null | corev1.#Probe
		terminationGracePeriodSeconds: *30 | int & >=0
		priorityClassName:             *"" | string
		nodeSelector: *{[string]: string} | {[string]: string}
		tolerations: *[] | [...corev1.#Toleration]
		affinity: *{} | corev1.#Affinity
		topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]
		deploymentStrategy: *{} | {
			type?:          "Recreate" | "RollingUpdate"
			rollingUpdate?: appsv1.#RollingUpdateDeployment
		}
		service: {
			annotations: *{[string]: string} | {[string]: string}
			labels: *{[string]: string} | {[string]: string}
			type:                         *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
			clusterIP:                    *"" | string
			nodePortHttp:                 *30080 | int & >=30000 & <=32767
			nodePortHttps:                *30443 | int & >=30000 & <=32767
			servicePortHttp:              *80 | int & >0 & <=65535
			servicePortHttps:             *443 | int & >0 & <=65535
			servicePortHttpName:          *"http" | string
			servicePortHttpsName:         *"https" | string
			servicePortHttpAppProtocol?:  string
			servicePortHttpsAppProtocol?: string
			loadBalancerIP:               *"" | string
			loadBalancerSourceRanges: *[] | [...string]
			externalIPs: *[] | [...string]
			externalTrafficPolicy: *"" | "Cluster" | "Local"
			sessionAffinity:       *"" | "ClientIP" | "None"
			sessionAffinityConfig: *{} | corev1.#SessionAffinityConfig
			publishNotReadyAddresses?: bool
		}
		metrics: {
			enabled: *false | bool
			service: {
				type:      *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
				clusterIP: *"" | string
				annotations: *{[string]: string} | {[string]: string}
				labels: *{[string]: string} | {[string]: string}
				servicePort: *9300 | int & >0 & <=65535
				portName:    *"metrics" | string
			}
			serviceMonitor: {
				enabled:       *false | bool
				interval:      *"30s" | string
				scrapeTimeout: *"3s" | string
				relabelings: *[] | [...{...}]
				metricRelabelings: *[] | [...{...}]
				selector: *{[string]: string} | {[string]: string}
				scheme: *"" | string
				tlsConfig: *{} | {...}
				namespace: *"" | string
				labels: *{[string]: string} | {[string]: string}
				annotations: *{[string]: string} | {[string]: string}
			}
		}
		route: {
			main:     #RouteConfig
			[string]: #RouteConfig
		}
	}

	// Authentik worker configuration.
	worker: {
		enabled:  *true | bool
		name:     *"worker" | string
		replicas: *1 | int & >=0
		autoscaling: {
			enabled:                           *false | bool
			annotations?:                      timoniv1.#Annotations
			minReplicas:                       *1 | int & >=1
			maxReplicas:                       *5 | int & >=1
			targetCPUUtilizationPercentage:    *50 | null | int & >0 & <=100
			targetMemoryUtilizationPercentage: *null | int & >0 & <=100
			behavior: *{} | autoscalingv2.#HorizontalPodAutoscalerBehavior
			metrics: *[] | [...autoscalingv2.#MetricSpec]
		}
		pdb: {
			enabled: *false | bool
			labels: *{[string]: string} | {[string]: string}
			annotations: *{[string]: string} | {[string]: string}
			minAvailable:   *"" | int | string
			maxUnavailable: *"" | int | string
		}
		image: {
			repository: *"" | string
			tag:        *"" | string & strings.MaxRunes(128)
			digest:     *"" | string
			pullPolicy: *"" | "IfNotPresent" | "Always" | "Never"
		}
		imagePullSecrets: *[] | [...corev1.#LocalObjectReference]
		env: *[] | [...corev1.#EnvVar]
		envFrom: *[] | [...corev1.#EnvFromSource]
		lifecycle: *{} | corev1.#Lifecycle
		extraContainers: *[] | [...corev1.#Container]
		initContainers: *[] | [...corev1.#Container]
		volumeMounts: *[] | [...corev1.#VolumeMount]
		volumes: *[] | [...corev1.#Volume]
		deploymentAnnotations: *{[string]: string} | {[string]: string}
		podAnnotations: *{[string]: string} | {[string]: string}
		podLabels: *{[string]: string} | {[string]: string}
		resources: *{} | corev1.#ResourceRequirements
		containerPorts: {
			http:    *9000 | int & >0 & <=65535
			metrics: *9300 | int & >0 & <=65535
		}
		hostNetwork: *false | bool
		dnsConfig: *{} | corev1.#PodDNSConfig
		dnsPolicy:                    *"" | string
		serviceAccountName:           *null | string
		automountServiceAccountToken: *false | null | bool
		securityContext: *{} | corev1.#PodSecurityContext
		containerSecurityContext: *{} | corev1.#SecurityContext
		livenessProbe: *{
			failureThreshold:    3
			initialDelaySeconds: 5
			periodSeconds:       10
			successThreshold:    1
			timeoutSeconds:      3
			exec: command: ["ak", "healthcheck"]
		} | null | corev1.#Probe
		readinessProbe: *{
			failureThreshold:    3
			initialDelaySeconds: 5
			periodSeconds:       10
			successThreshold:    1
			timeoutSeconds:      3
			exec: command: ["ak", "healthcheck"]
		} | null | corev1.#Probe
		startupProbe: *{
			failureThreshold:    60
			initialDelaySeconds: 30
			periodSeconds:       10
			successThreshold:    1
			timeoutSeconds:      3
			exec: command: ["ak", "healthcheck"]
		} | null | corev1.#Probe
		terminationGracePeriodSeconds: *30 | int & >=0
		priorityClassName:             *"" | string
		nodeSelector: *{[string]: string} | {[string]: string}
		tolerations: *[] | [...corev1.#Toleration]
		affinity: *{} | corev1.#Affinity
		topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]
		deploymentStrategy: *{} | {
			type?:          "Recreate" | "RollingUpdate"
			rollingUpdate?: appsv1.#RollingUpdateDeployment
		}
		metrics: {
			enabled: *false | bool
			service: {
				type:      *"ClusterIP" | "NodePort" | "LoadBalancer" | "ExternalName"
				clusterIP: *"" | string
				annotations: *{[string]: string} | {[string]: string}
				labels: *{[string]: string} | {[string]: string}
				servicePort: *9300 | int & >0 & <=65535
				portName:    *"metrics" | string
			}
			serviceMonitor: {
				enabled:       *false | bool
				interval:      *"30s" | string
				scrapeTimeout: *"3s" | string
				relabelings: *[] | [...{...}]
				metricRelabelings: *[] | [...{...}]
				selector: *{[string]: string} | {[string]: string}
				scheme: *"" | string
				tlsConfig: *{} | {...}
				namespace: *"" | string
				labels: *{[string]: string} | {[string]: string}
				annotations: *{[string]: string} | {[string]: string}
			}
		}
	}

	// ServiceAccount and RBAC configuration.
	serviceAccount: {
		create: *true | bool
		annotations: *{[string]: string} | {[string]: string}
		fullnameOverride: *"authentik" | string
		serviceAccountSecret: {
			enabled: *false | bool
		}
		clusterRole: {
			enabled: *true | bool
		}
	}

	// GeoIP sidecar configuration.
	geoip: {
		enabled:        *false | bool
		editionIds:     *"GeoLite2-City GeoLite2-ASN" | string
		updateInterval: *8 | int & >0
		accountId:      *"" | string
		licenseKey:     *"" | string
		existingSecret: {
			secretName: *"" | string
			accountId:  *"account_id" | string
			licenseKey: *"license_key" | string
		}
		image!: timoniv1.#Image
		env: *[] | [...corev1.#EnvVar]
		envFrom: *[] | [...corev1.#EnvFromSource]
		volumeMounts: *[] | [...corev1.#VolumeMount]
		resources: *{} | corev1.#ResourceRequirements
		containerSecurityContext: *{} | corev1.#SecurityContext
		if enabled {
			editionIds: !=""
			if existingSecret.secretName == "" {
				accountId:  !=""
				licenseKey: !=""
			}
		}
	}

	// PrometheusRule configuration.
	prometheus: {
		rules: {
			enabled:   *false | bool
			namespace: *"" | string
			selector: *{[string]: string} | {[string]: string}
			labels: *{[string]: string} | {[string]: string}
			annotations: *{[string]: string} | {[string]: string}
			additionalRuleGroupAnnotations: *{[string]: string} | {[string]: string}
		}
	}

	// Optional PostgreSQL deployment (mirrors Bitnami PostgreSQL subchart in charts/authentik).
	postgresql: {
		enabled: *false | bool
		image: {
			registry:   *"docker.io" | string
			repository: *"library/postgres" | string
			tag:        *"17.11-trixie" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		auth: {
			username:         *"authentik" | string
			database:         *"authentik" | string
			password:         *"" | string
			postgresPassword: *"" | string
			existingSecret:   *"" | string
		}
		primary: {
			args: *["-c", "config_file=/bitnami/postgresql/conf/postgresql.conf", "-c", "hba_file=/bitnami/postgresql/conf/pg_hba.conf"] | [...string]
			configuration: *"""
				listen_addresses = '*'
				port = '5432'
				wal_level = 'replica'
				fsync = 'on'
				hot_standby = 'on'
				log_connections = 'false'
				log_disconnections = 'false'
				log_hostname = 'false'
				client_min_messages = 'error'
				include_dir = 'conf.d'
				""" | string
			pgHbaConfiguration: *"""
				host     all             all             0.0.0.0/0               scram-sha-256
				host     all             all             ::/0                    scram-sha-256
				local    all             all                                     scram-sha-256
				host     all             all        127.0.0.1/32                 scram-sha-256
				host     all             all        ::1/128                      scram-sha-256
				""" | string
			extendedConfiguration: *"""
				max_connections = 500
				""" | string
			extraEnvVars: *[{
				name:  "POSTGRES_DB"
				value: "authentik"
			}] | [...corev1.#EnvVar]
			resourcesPreset: *"none" | string
			resources: *{} | corev1.#ResourceRequirements
			persistence: {
				enabled:      *true | bool
				storageClass: *"" | string
				accessModes: *["ReadWriteOnce"] | [...string]
				size: *"8Gi" | string
			}
			containerSecurityContext: *{
				allowPrivilegeEscalation: false
				capabilities: drop: ["ALL"]
				privileged:             false
				readOnlyRootFilesystem: true
				runAsGroup:             1001
				runAsNonRoot:           true
				runAsUser:              1001
				seccompProfile: type: "RuntimeDefault"
			} | corev1.#SecurityContext
			extraVolumeMounts: *[{
				name:      "postgresql-socket"
				mountPath: "/var/run/postgresql"
			}] | [...corev1.#VolumeMount]
			extraVolumes: *[{
				name: "postgresql-socket"
				emptyDir: {}
			}] | [...corev1.#Volume]
		}
		readReplicas: {
			resourcesPreset: *"none" | string
		}
		backup: {
			resourcesPreset: *"none" | string
		}
		passwordUpdateJob: {
			resourcesPreset: *"none" | string
		}
		volumePermissions: {
			resourcesPreset: *"none" | string
			image: {
				repository: *"debian" | string
				tag:        *"13-slim" | string
			}
		}
		metrics: {
			resourcesPreset: *"none" | string
			image: {
				repository: *"prometheuscommunity/postgres-exporter" | string
				tag:        *"v0.19.1" | string
			}
		}
	}

	// Additional Kubernetes resources to deploy alongside Authentik.
	additionalObjects: *[] | [...{
		apiVersion: string
		kind:       string
		metadata: {
			name: string
			...
		}
		...
	}]

	// Test hook disabled by default.
	test: {
		enabled: *false | bool
	}
}

#RouteConfig: {
	enabled:    *false | bool
	apiVersion: *"gateway.networking.k8s.io/v1" | string
	kind:       *"HTTPRoute" | string
	annotations: *{[string]: string} | {[string]: string}
	labels: *{[string]: string} | {[string]: string}
	hostnames: *[] | [...string]
	parentRefs: *[] | [...{...}]
	httpsRedirect: *false | bool
	https:         *false | bool
	matches?: [...{...}]
	filters: *[] | [...{...}]
	additionalRules: *[] | [...{...}]
}

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.authentik.enabled && config.authentik.existingSecret.secretName == "" {
			secret: #Secret & {#config: config}
		}

		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
			role: #Role & {#config: config}
			roleBinding: #RoleBinding & {#config: config}
			if config.serviceAccount.clusterRole.enabled {
				clusterRole: #ClusterRole & {#config: config}
				clusterRoleBinding: #ClusterRoleBinding & {#config: config}
			}
			if config.serviceAccount.serviceAccountSecret.enabled {
				saSecret: #ServiceAccountSecret & {#config: config}
			}
		}

		if config.server.enabled {
			serverDeploy: #ServerDeployment & {#config: config}
			serverSvc: #ServerService & {#config: config}
			if config.server.autoscaling.enabled {
				serverHpa: #ServerHPA & {#config: config}
			}
			if config.server.pdb.enabled {
				serverPdb: #ServerPDB & {#config: config}
			}
			for rName, rCfg in config.server.route if rCfg.enabled {
				"serverRoute-\(rName)": #ServerRoute & {
					#config:    config
					#routeName: rName
					#route:     rCfg
				}
			}
			if config.server.metrics.enabled {
				serverMetricsSvc: #ServerMetricsService & {#config: config}
				if config.server.metrics.serviceMonitor.enabled {
					serverServiceMonitor: #ServerServiceMonitor & {#config: config}
				}
			}
		}

		if config.worker.enabled {
			workerDeploy: #WorkerDeployment & {#config: config}
			if config.worker.autoscaling.enabled {
				workerHpa: #WorkerHPA & {#config: config}
			}
			if config.worker.pdb.enabled {
				workerPdb: #WorkerPDB & {#config: config}
			}
			if config.worker.metrics.enabled {
				workerMetricsSvc: #WorkerMetricsService & {#config: config}
				if config.worker.metrics.serviceMonitor.enabled {
					workerServiceMonitor: #WorkerServiceMonitor & {#config: config}
				}
			}
		}

		if config.prometheus.rules.enabled {
			prometheusRule: #PrometheusRule & {#config: config}
		}

		if config.postgresql.enabled {
			pgNetworkPolicy: #PostgreSQLNetworkPolicy & {#config: config}
			pgPdb: #PostgreSQLPDB & {#config: config}
			pgSa: #PostgreSQLServiceAccount & {#config: config}
			if config.postgresql.auth.existingSecret == "" {
				pgSecret: #PostgreSQLSecret & {#config: config}
			}
			pgConfigMap: #PostgreSQLConfigMap & {#config: config}
			pgExtendedConfigMap: #PostgreSQLExtendedConfigMap & {#config: config}
			pgHeadlessSvc: #PostgreSQLHeadlessService & {#config: config}
			pgSvc: #PostgreSQLService & {#config: config}
			pgSts: #PostgreSQLStatefulSet & {#config: config}
		}

		for i, obj in config.additionalObjects {
			"additionalObject-\(i)": obj
		}
	}

	tests: {}
}
