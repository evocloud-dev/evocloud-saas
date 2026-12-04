package templates

import (
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Reusable probe configuration schema
#ProbeConfig: {
	enabled:             *true | bool
	initialDelaySeconds: *0 | int & >=0
	periodSeconds:       *10 | int & >0
	timeoutSeconds:      *5 | int & >0
	failureThreshold:    *3 | int & >0
}

// Config defines the schema and defaults for the Instance values.
#Config: {
	// The kubeVersion is set at apply-time by querying the Kubernetes API.
	kubeVersion!: string
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.20.0"}

	// Module version for labels
	moduleVersion!: string

	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels: timoniv1.#Labels
	metadata: annotations?: timoniv1.#Annotations

	// Component metadata and label selectors
	components: {
		api:            timoniv1.#MetaComponent & {#Meta: metadata, #Component: "api"}
		ui:             timoniv1.#MetaComponent & {#Meta: metadata, #Component: "ui"}
		nginx:          timoniv1.#MetaComponent & {#Meta: metadata, #Component: "nginx"}
		worker:         timoniv1.#MetaComponent & {#Meta: metadata, #Component: "worker"}
		scheduler:     timoniv1.#MetaComponent & {#Meta: metadata, #Component: "scheduler"}
		migrate:       timoniv1.#MetaComponent & {#Meta: metadata, #Component: "migrate"}
		db:            timoniv1.#MetaComponent & {#Meta: metadata, #Component: "db"}
		dbHeadless:    timoniv1.#MetaComponent & {#Meta: metadata, #Component: "db-headless"}
		redis:         timoniv1.#MetaComponent & {#Meta: metadata, #Component: "redis"}
		redisHeadless: timoniv1.#MetaComponent & {#Meta: metadata, #Component: "redis-headless"}
		routes:        timoniv1.#MetaComponent & {#Meta: metadata, #Component: "routes"}
		nginxConfig:    timoniv1.#MetaComponent & {#Meta: metadata, #Component: "nginx-config"}
		env:            timoniv1.#MetaComponent & {#Meta: metadata, #Component: "env"}
		secret:         timoniv1.#MetaComponent & {#Meta: metadata, #Component: "secret"}
		externalSecret: timoniv1.#MetaComponent & {#Meta: metadata, #Component: "externalsecret"}
		storage:        timoniv1.#MetaComponent & {#Meta: metadata, #Component: "storage"}
	}

	// Whether to create and mount the local storage PVC across PHP workloads
	#useLocalStoragePVC: objectStorage.provider == "local" && objectStorage.persistence.enabled

	// Effective application secret name (external/existing Secret vs bundled Secret)
	#secretName: [
		if opnform.existingSecret != "" { opnform.existingSecret },
		components.secret.name,
	][0]

	// Effective ServiceAccount name across all workloads
	#serviceAccountName: [
		if serviceAccount.name != "" { serviceAccount.name },
		if serviceAccount.create { metadata.name },
		"default",
	][0]

	// =========================================================================
	// 1. OPNFORM APPLICATION SETTINGS (aligned with api/.env.example)
	// =========================================================================
	opnform: {
		appName:            *"OpnForm" | string
		appEnv:             *"production" | string
		appDebug:           *false | bool
		appUrl:             *"http://localhost:3000" | string
		frontUrl:           *"http://localhost:3000" | string
		publicApiBase:      *"/api" | string
		trustedProxies:     *"*" | string
		existingSecret:     *"" | string
		appKey:             *"base64:dGhpcy1pcy1hLWRlZmF1bHQtMzItYnl0ZS1hcHBrZXk=" | string
		jwtSecret:          *"GENERATE_JWT_SECRET_OR_OVERRIDE_IN_VALUES" | string
		frontApiSecret:     *"GENERATE_FRONT_API_SECRET_OR_OVERRIDE_IN_VALUES" | string
		passportPrivateKey: *"" | string
		passportPublicKey:  *"" | string
		extraEnv:           *[] | [...corev1.#EnvVar]
		extraEnvFrom:       *[] | [...corev1.#EnvFromSource]
	}

	// =========================================================================
	// 2. WORKLOAD 1: API (Laravel PHP-FPM)
	// =========================================================================
	api: {
		replicaCount: *1 | int & >0
		image:        timoniv1.#Image
		php: {
			memoryLimit:       *"1G" | string
			maxExecutionTime:  *"600" | string
			uploadMaxFilesize: *"64M" | string
			postMaxSize:       *"64M" | string
		}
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
		autoscaling: {
			enabled:                        *false | bool
			minReplicas:                    *2 | int & >0
			maxReplicas:                    *5 | int & >0
			targetCPUUtilizationPercentage: *70 | int & >0 & <=100
		}
		podDisruptionBudget: {
			enabled:      *false | bool
			minAvailable: *1 | int & >0
		}
		probes: {
			startup: #ProbeConfig & {
				initialDelaySeconds: *5 | int & >=0
				periodSeconds:       *5 | int & >0
				timeoutSeconds:      *10 | int & >0
				failureThreshold:    *24 | int & >0
			}
			liveness: #ProbeConfig & {
				periodSeconds:  *30 | int & >0
				timeoutSeconds: *15 | int & >0
			}
			readiness: #ProbeConfig & {
				periodSeconds:  *15 | int & >0
				timeoutSeconds: *10 | int & >0
			}
		}
	}

	// =========================================================================
	// 3. WORKLOAD 2: UI (Nuxt 4 Client)
	// =========================================================================
	ui: {
		replicaCount: *1 | int & >0
		image:        timoniv1.#Image
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | timoniv1.#CPUQuantity
				memory: *"256Mi" | timoniv1.#MemoryQuantity
			}
			limits: {
				cpu:    *"500m" | timoniv1.#CPUQuantity
				memory: *"512Mi" | timoniv1.#MemoryQuantity
			}
		}
		autoscaling: {
			enabled:                        *false | bool
			minReplicas:                    *2 | int & >0
			maxReplicas:                    *5 | int & >0
			targetCPUUtilizationPercentage: *70 | int & >0 & <=100
		}
		podDisruptionBudget: {
			enabled:      *false | bool
			minAvailable: *1 | int & >0
		}
		probes: {
			startup: #ProbeConfig & {
				initialDelaySeconds: *5 | int & >=0
				periodSeconds:       *5 | int & >0
				timeoutSeconds:      *5 | int & >0
				failureThreshold:    *18 | int & >0
			}
			liveness: #ProbeConfig & {
				periodSeconds:  *30 | int & >0
				timeoutSeconds: *10 | int & >0
			}
			readiness: #ProbeConfig & {
				periodSeconds:  *10 | int & >0
				timeoutSeconds: *5 | int & >0
			}
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			runAsNonRoot:        *true | bool
			runAsUser:           *65510 | int
			runAsGroup:          *65510 | int
			fsGroup:             *65510 | int
			fsGroupChangePolicy: *"OnRootMismatch" | string
			seccompProfile: type: *"RuntimeDefault" | string
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			readOnlyRootFilesystem:   *false | bool
			capabilities: drop: *["ALL"] | [...string]
		}
	}

	// =========================================================================
	// 3b. STANDALONE NGINX REVERSE PROXY (HTTP -> UI :3000 & API FastCGI :9000)
	// =========================================================================
	nginx: {
		replicaCount: *1 | int & >0
		image:        timoniv1.#Image
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"50m" | timoniv1.#CPUQuantity
				memory: *"64Mi" | timoniv1.#MemoryQuantity
			}
			limits: {
				cpu:    *"200m" | timoniv1.#CPUQuantity
				memory: *"128Mi" | timoniv1.#MemoryQuantity
			}
		}
		autoscaling: {
			enabled:                        *false | bool
			minReplicas:                    *2 | int & >0
			maxReplicas:                    *5 | int & >0
			targetCPUUtilizationPercentage: *70 | int & >0 & <=100
		}
		podDisruptionBudget: {
			enabled:      *false | bool
			minAvailable: *1 | int & >0
		}
		probes: {
			startup: #ProbeConfig & {
				initialDelaySeconds: *2 | int & >=0
				periodSeconds:       *5 | int & >0
				timeoutSeconds:      *5 | int & >0
				failureThreshold:    *12 | int & >0
			}
			liveness: #ProbeConfig & {
				initialDelaySeconds: *5 | int & >=0
				periodSeconds:       *20 | int & >0
				timeoutSeconds:      *5 | int & >0
			}
			readiness: #ProbeConfig & {
				initialDelaySeconds: *2 | int & >=0
				periodSeconds:       *10 | int & >0
				timeoutSeconds:      *5 | int & >0
			}
		}
	}

	// =========================================================================
	// 4. WORKLOAD 3: QUEUE WORKER
	// =========================================================================
	worker: {
		enabled:                       *true | bool
		replicaCount:                  *1 | int & >=0
		image:                         timoniv1.#Image
		terminationGracePeriodSeconds: *60 | int & >0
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
		probes: {
			startup: #ProbeConfig & {
				initialDelaySeconds: *5 | int & >=0
				periodSeconds:       *5 | int & >0
				timeoutSeconds:      *5 | int & >0
				failureThreshold:    *12 | int & >0
			}
			liveness: #ProbeConfig & {
				periodSeconds:  *60 | int & >0
				timeoutSeconds: *10 | int & >0
			}
		}
	}

	// =========================================================================
	// 5. WORKLOAD 4: SCHEDULER
	// =========================================================================
	scheduler: {
		enabled: *true | bool
		image:   timoniv1.#Image
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"50m" | timoniv1.#CPUQuantity
				memory: *"128Mi" | timoniv1.#MemoryQuantity
			}
			limits: {
				cpu:    *"200m" | timoniv1.#CPUQuantity
				memory: *"256Mi" | timoniv1.#MemoryQuantity
			}
		}
		probes: {
			startup: #ProbeConfig & {
				initialDelaySeconds: *10 | int & >=0
				periodSeconds:       *10 | int & >0
				timeoutSeconds:      *15 | int & >0
				failureThreshold:    *12 | int & >0
			}
			liveness: #ProbeConfig & {
				periodSeconds:  *60 | int & >0
				timeoutSeconds: *30 | int & >0
			}
		}
	}

	// =========================================================================
	// 6. DATABASE MIGRATION JOB
	// =========================================================================
	migration: {
		enabled: *true | bool
	}

	// =========================================================================
	// 7. POSTGRESQL (Bundled StatefulSet vs. External RDS)
	// =========================================================================
	postgresql: {
		enabled:      *true | bool
		architecture: *"standalone" | string
		image:        timoniv1.#Image
		auth: {
			database:                  *"opnform" | string
			username:                  *"opnform" | string
			password:                  *"opnform_secret" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"postgres-password" | string
		}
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
		probes: {
			startup: #ProbeConfig & {
				initialDelaySeconds: *5 | int & >=0
				periodSeconds:       *5 | int & >0
				timeoutSeconds:      *5 | int & >0
				failureThreshold:    *24 | int & >0
			}
			liveness: #ProbeConfig & {
				periodSeconds:  *15 | int & >0
				timeoutSeconds: *5 | int & >0
			}
			readiness: #ProbeConfig & {
				periodSeconds:  *10 | int & >0
				timeoutSeconds: *5 | int & >0
			}
		}
		standalone: {
			persistence: {
				enabled:          *true | bool
				size:             *"8Gi" | string
				storageClassName: *"" | string
			}
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			fsGroup:             *999 | int
			fsGroupChangePolicy: *"OnRootMismatch" | string
			seccompProfile: type: *"RuntimeDefault" | string
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			readOnlyRootFilesystem:   *false | bool
			runAsNonRoot:             *true | bool
			runAsUser:                *999 | int
			runAsGroup:               *999 | int
			capabilities: drop: *["ALL"] | [...string]
		}
		external: {
			enabled:        *false | bool
			host:           *"" | string
			port:           *5432 | int & >0 & <=65535
			database:       *"opnform" | string
			username:       *"opnform" | string
			existingSecret: *"" | string
			passwordKey:    *"password" | string
		}
	}

	// =========================================================================
	// 8. REDIS (Bundled StatefulSet vs. External ElastiCache)
	// =========================================================================
	redis: {
		enabled:      *true | bool
		architecture: *"standalone" | string
		image:        timoniv1.#Image
		auth: {
			enabled:                   *false | bool
			password:                  *"" | string
			existingSecret:            *"" | string
			existingSecretPasswordKey: *"redis-password" | string
		}
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"50m" | timoniv1.#CPUQuantity
				memory: *"128Mi" | timoniv1.#MemoryQuantity
			}
			limits: {
				cpu:    *"500m" | timoniv1.#CPUQuantity
				memory: *"512Mi" | timoniv1.#MemoryQuantity
			}
		}
		probes: {
			startup: #ProbeConfig & {
				initialDelaySeconds: *5 | int & >=0
				periodSeconds:       *5 | int & >0
				timeoutSeconds:      *5 | int & >0
				failureThreshold:    *12 | int & >0
			}
			liveness: #ProbeConfig & {
				periodSeconds:  *15 | int & >0
				timeoutSeconds: *5 | int & >0
			}
			readiness: #ProbeConfig & {
				periodSeconds:  *10 | int & >0
				timeoutSeconds: *5 | int & >0
			}
		}
		standalone: {
			persistence: {
				enabled:          *true | bool
				size:             *"1Gi" | string
				storageClassName: *"" | string
			}
		}
		podSecurityContext: corev1.#PodSecurityContext & {
			fsGroup:             *999 | int
			fsGroupChangePolicy: *"OnRootMismatch" | string
			seccompProfile: type: *"RuntimeDefault" | string
		}
		securityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			readOnlyRootFilesystem:   *false | bool
			runAsNonRoot:             *true | bool
			runAsUser:                *999 | int
			runAsGroup:               *999 | int
			capabilities: drop: *["ALL"] | [...string]
		}
		external: {
			enabled:        *false | bool
			host:           *"" | string
			port:           *6379 | int & >0 & <=65535
			database:       *0 | int & >=0
			existingSecret: *"" | string
			passwordKey:    *"redis-password" | string
		}
	}

	// =========================================================================
	// 9. TRANSACTIONAL EMAIL (SMTP)
	// =========================================================================
	smtp: {
		enabled:        *false | bool
		host:           *"" | string
		port:           *587 | int & >0 & <=65535
		encryption:     *"tls" | string
		fromAddress:    *"notifications@example.com" | string
		fromName:       *"OpnForm" | string
		existingSecret: *"" | string
		usernameKey:    *"username" | string
		passwordKey:    *"password" | string
	}

	// =========================================================================
	// 10. OBJECT STORAGE (Form File Uploads: Local PVC vs. S3)
	// =========================================================================
	objectStorage: {
		provider: *"local" | "s3"
		persistence: {
			enabled:          *true | bool
			size:             *"10Gi" | string
			storageClassName: *"" | string
			accessMode:       *"ReadWriteOnce" | string
		}
		s3: {
			bucket:         *"" | string
			region:         *"us-east-1" | string
			endpoint:       *"" | string
			forcePathStyle: *false | bool
			existingSecret: *"" | string
			accessKeyKey:   *"access-key" | string
			secretKeyKey:   *"secret-key" | string
		}
	}

	// =========================================================================
	// 11. EXTERNAL SECRETS OPERATOR
	// =========================================================================
	externalSecrets: {
		enabled:         *false | bool
		refreshInterval: *"1h" | string
		items:           *[] | [...#ExternalSecretItem]
	}

	// =========================================================================
	// 12. SERVICE ACCOUNT
	// =========================================================================
	serviceAccount: {
		create:                       *true | bool
		name:                         *"" | string
		annotations:                  *{} | timoniv1.#Annotations
		automountServiceAccountToken: *false | bool
	}

	// =========================================================================
	// 13. GATEWAY API (HTTPRoute)
	// =========================================================================
	gatewayAPI: {
		enabled:     *false | bool
		annotations: *{} | timoniv1.#Annotations
		labels:      *{} | timoniv1.#Labels
		parentRefs: *[
			{
				name:      "shared-gateway"
				namespace: "gateway-system"
			},
		] | [...#HTTPRouteParentRef]
		hostnames:  *["forms.example.com"] | [...string]
		rules:      [...#HTTPRouteRule] & (*#defaultHTTPRouteRules | _)
		httpRoutes: *[] | [...#HTTPRouteItem]
	}

	// Default OpnForm HTTPRoute rules (used when gatewayAPI.rules is not overridden or empty)
	#defaultHTTPRouteRules: [...#HTTPRouteRule] & [
		{
			backend: "nginx"
			matches: [{path: {type: "PathPrefix", value: "/"}}]
		},
	]

	// =========================================================================
	// 14. POD SECURITY CONTEXT & SCHEDULING
	// =========================================================================
	podSecurityContext: corev1.#PodSecurityContext & {
		fsGroup: *33 | int
	}

	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		privileged:               *false | bool
		capabilities: {
			drop: *["ALL"] | [...string]
			add:  *["CHOWN", "DAC_OVERRIDE", "FOWNER", "NET_BIND_SERVICE", "SETGID", "SETUID"] | [...string]
		}
	}

	nodeSelector: *{} | {[string]: string}
	tolerations: *[] | [...corev1.#Toleration]
	affinity: *{} | corev1.#Affinity
	topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]

	test: {
		enabled: *false | bool
		image!:  timoniv1.#Image
	}
}

// Gateway API HTTPRoute auxiliary schemas
#HTTPRouteParentRef: {
	group?:       string
	kind?:        string
	name!:        string
	namespace?:   string
	sectionName?: string
	port?:        int
}

#HTTPRouteRule: {
	backend:            *"nginx" | "ui" | "api"
	matches:            *[] | [...]
	filters:            *[] | [...]
	backendRefs:        *[] | [...]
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

// ExternalSecret item schema (mirrors Documenso's ESO pattern)
#ExternalSecretItem: {
	name:        *"" | string
	labels:      *{} | timoniv1.#Labels
	annotations: *{} | timoniv1.#Annotations
	spec!: {
		refreshInterval: *"" | string
		secretStoreRef?: {
			name!: string
			kind?: *"ClusterSecretStore" | "SecretStore"
		}
		target: {
			name:            *"" | string
			creationPolicy?: string
			deletionPolicy?: string
			[string]:        _
		}
		data?:     [...]
		dataFrom?: [...]
		[string]:  _
	}
}

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}
		cmNginx: #NginxConfigMap & {#config: config}
		cmEnv:   #AppConfigMap & {#config: config}
		if config.opnform.existingSecret == "" {
			secret: #AppSecret & {#config: config}
		}

		if config.externalSecrets.enabled {
			for i, item in config.externalSecrets.items {
				"externalsecret_\(i)": #ExternalSecret & {#config: config, #item: item}
			}
		}

		if config.#useLocalStoragePVC {
			storagePVC: #StoragePVC & {#config: config}
		}

		apiDeploy: #APIDeployment & {#config: config}
		apiSvc:    #APIService & {#config: config}
		if config.api.autoscaling.enabled {
			apiHPA: #APIHorizontalPodAutoscaler & {#config: config}
		}
		if config.api.podDisruptionBudget.enabled {
			apiPDB: #APIPodDisruptionBudget & {#config: config}
		}

		uiDeploy: #UIDeployment & {#config: config}
		uiSvc:    #UIService & {#config: config}
		if config.ui.autoscaling.enabled {
			uiHPA: #UIHorizontalPodAutoscaler & {#config: config}
		}
		if config.ui.podDisruptionBudget.enabled {
			uiPDB: #UIPodDisruptionBudget & {#config: config}
		}

		nginxDeploy: #NginxDeployment & {#config: config}
		nginxSvc:    #NginxService & {#config: config}
		if config.nginx.autoscaling.enabled {
			nginxHPA: #NginxHorizontalPodAutoscaler & {#config: config}
		}
		if config.nginx.podDisruptionBudget.enabled {
			nginxPDB: #NginxPodDisruptionBudget & {#config: config}
		}

		if config.worker.enabled {
			workerDeploy: #WorkerDeployment & {#config: config}
		}

		if config.scheduler.enabled {
			schedulerDeploy: #SchedulerDeployment & {#config: config}
		}

		if config.migration.enabled {
			migrateJob: #MigrationJob & {#config: config}
		}

		if config.postgresql.enabled {
			dbSvc:         #PostgreSQLService & {#config: config}
			dbHeadlessSvc: #PostgreSQLHeadlessService & {#config: config}
			dbStatefulSet: #PostgreSQLStatefulSet & {#config: config}
		}

		if config.redis.enabled {
			redisSvc:         #RedisService & {#config: config}
			redisHeadlessSvc: #RedisHeadlessService & {#config: config}
			redisStatefulSet: #RedisStatefulSet & {#config: config}
		}

		if config.gatewayAPI.enabled {
			if len(config.gatewayAPI.parentRefs) > 0 {
				httpRoute: #HTTPRoute & {#config: config}
			}
			for i, r in config.gatewayAPI.httpRoutes {
				"httproute_\(i)": #HTTPRouteItemResource & {#config: config, #route: r, #index: i}
			}
		}
	}

	tests: {}
}
