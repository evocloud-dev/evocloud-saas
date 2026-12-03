package templates

import (
	"list"
	"strings"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the Instance values.
#Config: {
	// The kubeVersion is a required field, set at apply-time
	// via timoni.cue by querying the user's Kubernetes API.
	kubeVersion!: string
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.26.0"}

	// Injected by Timoni at runtime.
	moduleVersion!: string

	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels:       timoniv1.#Labels
	metadata: annotations?: timoniv1.#Annotations

	selector: timoniv1.#Selector & {#Name: metadata.name}

	global: *{} | {...}
	nameOverride:     *"" | string
	fullnameOverride: *"" | string
	commonLabels: *{} | timoniv1.#Labels
	commonAnnotations: *{} | timoniv1.#Annotations

	metadata: labels: commonLabels

	// One monolithic replica; distributed HA is not supported.
	replicaCount: *1 | 1

	// OpenCloud container image (defaults set in images.cue).
	image!: timoniv1.#Image & {
		repository: string & strings.MinRunes(1)
		tag:        string & strings.MinRunes(1) & !="latest" & !="stable" & !="main" & !="master" & !="dev"
	}
	imagePullSecrets: *[] | [...corev1.#LocalObjectReference]

	server: {
		port:      *9200 | int & >=1024 & <=65535
		publicUrl: *"" | string 
		tls: {
			enabled:        *true | bool
			existingSecret: *"" | string
			// Optional inline PEM material used to render the TLS Secret (and backend CA ConfigMap)
			// when existingSecret is empty. In production prefer existingSecret.
			crt:        *"" | string
			key:        *"" | string
			caCrt:      *"" | string
			initImage!: timoniv1.#Image
		}
		trustedCaSecret: *"" | string
		trustedCaKey:    *"ca.crt" | string
		backendTLS: {
			enabled:  *true | bool
			hostname: *"" | string
			caCertificateRefs: *[] | [...{
				group: *"" | string
				kind:  *"ConfigMap" | string
				name!: string & strings.MinRunes(1)
			}]
			useSystemCAs: *false | bool
		}
	}

	extraEnv: *[] | [...corev1.#EnvVar]

	serviceAccount: {
		create: *true | bool
		name:   *"" | string
		annotations: *{} | timoniv1.#Annotations
		automountServiceAccountToken: *false | bool
	}

	service: {
		type: *"ClusterIP" | "NodePort" | "LoadBalancer"
		port: *9200 | int & >=1 & <=65535
		annotations: *{} | timoniv1.#Annotations
		ipFamilyPolicy: *"" | "SingleStack" | "PreferDualStack" | "RequireDualStack"
		ipFamilies: *[] | ([...("IPv4" | "IPv6")] & list.MaxItems(2))
	}

	#ExternalSecretItem: {
		name:             *"" | string
		fullnameOverride: *"" | string
		labels: *{} | timoniv1.#Labels
		annotations: *{} | timoniv1.#Annotations
		spec!: {
			refreshInterval?: string
			secretStoreRef?: {name?: string, kind?: string, ...}
			target?: {name?: string, creationPolicy?: string, ...}
			data?: [...{
				sourceRef?: {
					storeRef?: {name?: string, ...}
					generatorRef?: {name?: string, ...}
					...
				}
				...
			}]
			dataFrom?: [...{
				sourceRef?: {
					storeRef?: {name?: string, ...}
					generatorRef?: {name?: string, ...}
					...
				}
				...
			}]
			...
		}
	}

	externalSecrets: {
		enabled:         *false | bool
		refreshInterval: *"1h" | string
		items: *[] | [...#ExternalSecretItem]
	}

	#ProbeConfig: {
		enabled:          *true | bool
		failureThreshold: int & >0
		periodSeconds:    int & >0
		timeoutSeconds:   int & >0
	}

	probes: {
		startup: #ProbeConfig & {
			enabled:          *true | bool
			failureThreshold: *60 | int
			periodSeconds:    *5 | int
			timeoutSeconds:   *5 | int
		}
		readiness: #ProbeConfig & {
			enabled:          *true | bool
			failureThreshold: *3 | int
			periodSeconds:    *10 | int
			timeoutSeconds:   *5 | int
		}
		liveness: #ProbeConfig & {
			enabled:          *true | bool
			failureThreshold: *3 | int
			periodSeconds:    *20 | int
			timeoutSeconds:   *5 | int
		}
	}

	resources: corev1.#ResourceRequirements & {
		requests: {
			cpu:    *"250m" | string
			memory: *"512Mi" | string
		}
		limits: {
			cpu:    *"2" | string
			memory: *"2Gi" | string
		}
	}

	podSecurityContext: corev1.#PodSecurityContext & {
		runAsNonRoot:        *true | bool
		runAsUser:           *1000 | int
		runAsGroup:          *1000 | int
		fsGroup:             *1000 | int
		fsGroupChangePolicy: *"OnRootMismatch" | corev1.#PodFSGroupChangePolicy
		seccompProfile: type: *"RuntimeDefault" | corev1.#SeccompProfileType
	}

	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		readOnlyRootFilesystem:   *true | bool
		capabilities: drop: *["ALL"] | [...string]
	}

	podLabels: *{} | timoniv1.#Labels
	podAnnotations: *{} | timoniv1.#Annotations
	nodeSelector: *{} | {[string]: string}
	tolerations: *[] | [...corev1.#Toleration]
	affinity?: corev1.#Affinity
	topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]
	priorityClassName:             *"" | string
	terminationGracePeriodSeconds: *30 | int & >=0

	persistence: {
		enabled:       *true | bool
		existingClaim: *"" | string
		storageClass:  *"" | string
		size:          *"20Gi" | string
		accessModes: *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode]
		retain: *true | bool
		annotations: *{} | timoniv1.#Annotations
	}

	bootstrap: {
		password:       *"ChangeMeOpenCloud123!" | ("" | string & strings.MinRunes(16))
		existingSecret: *"" | string
		passwordKey:    *"admin-password" | string & strings.MinRunes(1) & =~"^[A-Za-z0-9._-]+$"
	}

	runtime: {
		temporarySize: *"1Gi" | string
	}

	metrics: {
		enabled:        *false | bool
		port:           *9464 | int & >=1024 & <=65535
		existingSecret: *"" | string
		// Optional inline Bearer token (at least 16 bytes) used to render the metrics Secret
		// when existingSecret is empty. In production prefer existingSecret.
		token:    *"" | string & strings.MinRunes(16)
		tokenKey: *"token" | string & strings.MinRunes(1) & =~"^[A-Za-z0-9._-]+$"
		image!:   timoniv1.#Image
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"10m" | string
				memory: *"32Mi" | string
			}
			limits: {
				cpu:    *"100m" | string
				memory: *"128Mi" | string
			}
		}
		serviceMonitor: {
			enabled: *false | bool
			labels: *{} | timoniv1.#Labels
			interval:      *"30s" | string
			scrapeTimeout: *"10s" | string
		}
		prometheusRule: {
			enabled: *false | bool
			labels: *{} | timoniv1.#Labels
			additionalRules: *[] | [...{...}]
		}
	}

	#GatewayHTTPRouteItem: {
		name: *"" | string
		labels: *{} | timoniv1.#Labels
		annotations: *{} | timoniv1.#Annotations
		parentRefs!: [...{
			name!:        string & strings.MinRunes(1)
			namespace?:   string
			group?:       string
			kind?:        string
			sectionName?: string
			port?:        int & >=1 & <=65535
		}] & [_, ...]
		hostnames: *[] | [...string]
		rules: *[] | [...{
			matches: *[] | [...{
				path?: {
					type?:  "Exact" | "PathPrefix" | "RegularExpression"
					value?: string
				}
				headers?: [...{...}]
				queryParams?: [...{...}]
				method?: string
			}]
			filters: *[] | [...{...}]
			backendRefs: *[] | [...{
				name!:      string & strings.MinRunes(1)
				namespace?: string
				group?:     string
				kind?:      string
				port?:      int & >=1 & <=65535
				weight?:    int & >=0
				filters?: [...{...}]
			}]
			omitDefaultBackend: *false | bool
		}]
	}

	gatewayAPI: {
		enabled: *false | bool
		httpRoutes: *[] | [...#GatewayHTTPRouteItem]
	}

	// Derived wiring values used across resource templates.
	_fullname: [
		if fullnameOverride != "" {fullnameOverride},
		metadata.name,
	][0]

	_saName: [
		if serviceAccount.create && serviceAccount.name != "" {serviceAccount.name},
		if serviceAccount.create {_fullname},
		if serviceAccount.name != "" {serviceAccount.name},
		"default",
	][0]

	_claimName: [
		if persistence.existingClaim != "" {persistence.existingClaim},
		_fullname,
	][0]

	_bootstrapConfigMapName: "\(_fullname)-bootstrap"

	_bootstrapSecretName: [
		if bootstrap.existingSecret != "" {bootstrap.existingSecret},
		"\(_fullname)-bootstrap",
	][0]

	_tlsSecretName: [
		if server.tls.existingSecret != "" {server.tls.existingSecret},
		"\(_fullname)-tls",
	][0]

	_autoGenerateTLS: server.tls.enabled && server.tls.existingSecret == "" && server.tls.crt == ""

	_backendCAConfigMapName: "\(_fullname)-backend-ca"
	_metricsResourceName:    "\(_fullname)-metrics"

	_metricsSecretName: [
		if metrics.existingSecret != "" {metrics.existingSecret},
		_metricsResourceName,
	][0]

	_publicUrl: [
		if server.publicUrl != "" {server.publicUrl},
		"https://\(_fullname).\(metadata.namespace).svc:\(service.port)",
	][0]

	_publicHostPort: strings.Split(strings.TrimPrefix(strings.TrimPrefix(_publicUrl, "https://"), "http://"), "/")[0]
	_publicHostname: [
		if strings.HasPrefix(_publicHostPort, "[") {strings.TrimPrefix(strings.Split(_publicHostPort, "]")[0], "[")},
		strings.Split(_publicHostPort, ":")[0],
	][0]

	_backendTLSHostname: [
		if server.backendTLS.hostname != "" {server.backendTLS.hostname},
		_publicHostname,
	][0]

	_nativeEnv: [...corev1.#EnvVar] & [
		{name: "OC_URL", value: _publicUrl},
		{name: "OC_INSECURE", value: "false"},
		{name: "PROXY_OIDC_INSECURE", value: "false"},
		{name: "AUTH_BEARER_OIDC_INSECURE", value: "false"},
		{name: "PROXY_ENABLE_BASIC_AUTH", value: "false"},
		{name: "OC_FORCE_CONFIG_OVERWRITE", value: "false"},
		{name: "OC_CONFIG_DIR", value: "/etc/opencloud"},
		{name: "OC_BASE_DATA_PATH", value: "/var/lib/opencloud"},
		{name: "IDM_CREATE_DEMO_USERS", value: "false"},
		{name: "PROXY_TLS", value: "\(server.tls.enabled)"},
		if server.tls.enabled {
			{name: "PROXY_TRANSPORT_TLS_CERT", value: "/tls/tls.crt"}
		},
		if server.tls.enabled {
			{name: "PROXY_TRANSPORT_TLS_KEY", value: "/tls/tls.key"}
		},
		{name: "PROXY_HTTP_ADDR", value: "0.0.0.0:\(server.port)"},
		{name: "PROXY_DEBUG_ADDR", value: "127.0.0.1:9205"},
		{name: "OC_LOG_LEVEL", value: "info"},
		{name: "OC_LOG_PRETTY", value: "false"},
		{name: "SSL_CERT_FILE", value: "/runtime-trust/ca.crt"},
		for e in extraEnv {e},
	]

	_opencloudMounts: [...corev1.#VolumeMount] & [
		{name: "workspace", mountPath: "/etc/opencloud", subPath: "config"},
		{name: "workspace", mountPath: "/var/lib/opencloud", subPath: "data"},
		{name: "tmp", mountPath: "/tmp"},
		{name: "runtime-trust", mountPath: "/runtime-trust", readOnly: true},
		if server.tls.enabled {
			{name: "tls", mountPath: "/tls", readOnly: true}
		},
		if server.trustedCaSecret != "" {
			{name: "trusted-ca", mountPath: "/trusted-ca", readOnly: true}
		},
	]

	// Cross-field validations matching templates/_helpers.tpl (opencloud.validate).
	if gatewayAPI.enabled && len(gatewayAPI.httpRoutes) == 0 {
		_gatewayRoutesErr: "gatewayAPI.httpRoutes is required" & false
	}
	if server.backendTLS.useSystemCAs && len(server.backendTLS.caCertificateRefs) > 0 {
		_backendTLSTrustErr: "Backend TLS requires either system or custom CA trust" & false
	}
	if gatewayAPI.enabled && server.tls.enabled && !server.backendTLS.enabled {
		_gatewayBackendTLSErr: "Native HTTPS Gateway backends require BackendTLSPolicy" & false
	}
	if gatewayAPI.enabled && server.tls.enabled && server.tls.existingSecret != "" && !server.backendTLS.useSystemCAs && len(server.backendTLS.caCertificateRefs) == 0 {
		_existingTLSTrustErr: "Existing TLS Secret requires explicit Gateway backend CA trust" & false
	}
	if !metrics.enabled && (metrics.serviceMonitor.enabled || metrics.prometheusRule.enabled) {
		_metricsDependentsErr: "Metrics must be enabled for ServiceMonitor or PrometheusRule" & false
	}
	if metrics.port == server.port || metrics.port == 9205 {
		_metricsPortErr: "Metrics port must differ from application and debug ports" & false
	}
	if server.publicUrl == "" && server.port != service.port {
		_publicUrlPortErr: "Set server.publicUrl when Service and application ports differ" & false
	}
	if server.publicUrl == "" && !server.tls.enabled {
		_publicUrlTLSErr: "Set the external HTTPS server.publicUrl when native TLS is disabled" & false
	}
	if metrics.token != "" && metrics.existingSecret != "" {
		_metricsTokenMutualExclusionErr: "Metrics token and existing Secret are mutually exclusive" & false
	}
	if (server.tls.crt != "" && server.tls.key == "") || (server.tls.crt == "" && server.tls.key != "") {
		_tlsInlinePairErr: "server.tls.crt and server.tls.key must both be set when providing inline TLS material" & false
	}
	for k, _ in commonLabels {
		if k == "app.kubernetes.io/name" || k == "app.kubernetes.io/instance" {
			_reservedCommonLabelErr: "Custom labels cannot override workload selectors" & false
		}
	}
	for k, _ in podLabels {
		if k == "app.kubernetes.io/name" || k == "app.kubernetes.io/instance" {
			_reservedPodLabelErr: "Custom labels cannot override workload selectors" & false
		}
	}
	let _managedEnv = [
		"OC_URL", "OC_INSECURE", "OC_CONFIG_DIR", "OC_BASE_DATA_PATH",
		"IDM_CREATE_DEMO_USERS", "IDM_ADMIN_PASSWORD", "PROXY_TLS",
		"PROXY_HTTP_ADDR", "PROXY_DEBUG_ADDR", "PROXY_DEBUG_TOKEN",
		"PROXY_DEBUG_PPROF", "PROXY_DEBUG_ZPAGES", "SSL_CERT_FILE",
		"PROXY_OIDC_INSECURE", "AUTH_BEARER_OIDC_INSECURE",
		"PROXY_ENABLE_BASIC_AUTH", "PROXY_TRANSPORT_TLS_CERT",
		"PROXY_TRANSPORT_TLS_KEY", "OC_FORCE_CONFIG_OVERWRITE",
	]
	for _, e in extraEnv {
		if list.Contains(_managedEnv, e.name) {
			_managedExtraEnvErr: "extraEnv cannot override managed setting \(e.name)" & false
		}
	}
	if gatewayAPI.enabled {
		let _routeNames = [
			for idx, route in gatewayAPI.httpRoutes {
				[
					if route.name != "" {route.name},
					if idx > 0 {"\(_fullname)-\(idx)"},
					_fullname,
				][0]
			},
		]
		for i, ni in _routeNames {
			for j, nj in _routeNames if i < j && ni == nj {
				_duplicateRouteNameErr: "HTTPRoute names must be unique: \(ni)" & false
			}
		}
	}
	if externalSecrets.enabled {
		for _, item in externalSecrets.items {
			let _hasStore = [
				if item.spec.secretStoreRef != _|_ if item.spec.secretStoreRef.name != _|_ if item.spec.secretStoreRef.name != "" {true},
				if item.spec.data != _|_ for d in item.spec.data if d.sourceRef != _|_ if d.sourceRef.storeRef != _|_ if d.sourceRef.storeRef.name != _|_ if d.sourceRef.storeRef.name != "" {true},
				if item.spec.data != _|_ for d in item.spec.data if d.sourceRef != _|_ if d.sourceRef.generatorRef != _|_ if d.sourceRef.generatorRef.name != _|_ if d.sourceRef.generatorRef.name != "" {true},
				if item.spec.dataFrom != _|_ for d in item.spec.dataFrom if d.sourceRef != _|_ if d.sourceRef.storeRef != _|_ if d.sourceRef.storeRef.name != _|_ if d.sourceRef.storeRef.name != "" {true},
				if item.spec.dataFrom != _|_ for d in item.spec.dataFrom if d.sourceRef != _|_ if d.sourceRef.generatorRef != _|_ if d.sourceRef.generatorRef.name != _|_ if d.sourceRef.generatorRef.name != "" {true},
				false,
			][0]
			if !_hasStore {
				_externalSecretStoreErr: "externalSecrets.items[].spec.secretStoreRef.name or sourceRef.storeRef.name/generatorRef.name is required" & false
			}
		}
	}
}

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}
		if config.persistence.enabled && config.persistence.existingClaim == "" {
			pvc: #PVC & {#config: config}
		}
		"bootstrap-cm": #BootstrapConfigMap & {#config: config}
		if config.bootstrap.existingSecret == "" {
			"bootstrap-secret": #BootstrapSecret & {#config: config}
		}
		if config.server.tls.enabled && config.server.tls.existingSecret == "" && config.server.tls.crt != "" && config.server.tls.key != "" {
			"tls-secret": #TLSSecret & {#config: config}
		}
		deploy: #Deployment & {#config: config}
		svc: #Service & {#config: config}
		if config.metrics.enabled {
			"metrics-cm": #MetricsConfigMap & {#config: config}
			"metrics-svc": #MetricsService & {#config: config}
			if config.metrics.existingSecret == "" {
				"metrics-secret": #MetricsSecret & {#config: config}
			}
			if config.metrics.serviceMonitor.enabled {
				"service-monitor": #ServiceMonitor & {#config: config}
			}
			if config.metrics.prometheusRule.enabled {
				"prometheus-rule": #PrometheusRule & {#config: config}
			}
		}
		if config.gatewayAPI.enabled {
			for i, route in config.gatewayAPI.httpRoutes {
				"httproute-\(i)": #HTTPRoute & {
					#config: config
					#route:  route
					#index:  i
				}
			}
			if config.server.tls.enabled && config.server.backendTLS.enabled {
				if config.server.tls.existingSecret == "" && config.server.tls.caCrt != "" {
					"backend-ca": #BackendCAConfigMap & {#config: config}
				}
				"backend-tls": #BackendTLSPolicy & {#config: config}
			}
		}
		if config.externalSecrets.enabled {
			for i, item in config.externalSecrets.items {
				"externalsecret-\(i)": #ExternalSecret & {
					#config: config
					#item:   item
				}
			}
		}
	}
}
