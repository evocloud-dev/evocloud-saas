package templates

import (
	"list"
	"strings"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the RustDesk Server OSS instance,
// mirroring the Helm chart values.yaml, values.schema.json, and validation rules.
#Config: {
	// The kubeVersion is set at apply-time via timoni.cue.
	kubeVersion!: string
	// RustDesk ordered startup requires Kubernetes >=1.29 with native SidecarContainers enabled.
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.29.0"}

	// The moduleVersion is set from the user-supplied module version.
	moduleVersion!: string

	// The Kubernetes metadata common to all resources.
	// The `metadata.name` and `metadata.namespace` fields are
	// set from the user-supplied instance name and namespace.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}

	// The labels allows adding `metadata.labels` to all resources.
	// The `app.kubernetes.io/name` and `app.kubernetes.io/version` labels
	// are automatically generated and can't be overwritten.
	metadata: labels: timoniv1.#Labels

	// The annotations allows adding `metadata.annotations` to all resources.
	metadata: annotations?: timoniv1.#Annotations

	// Override the app name in resource names.
	nameOverride: *"" | string
	// Override the complete resource name.
	fullnameOverride: *"" | string

	// Exactly one coordinated rendezvous/relay pair; horizontal scaling is unsupported.
	replicaCount: *1 | 1

	// Additional resource labels; selector labels cannot be overridden.
	commonLabels: *{} | (timoniv1.#Labels & {
		"app.kubernetes.io/name"?:     _|_
		"app.kubernetes.io/instance"?: _|_
	})
	// Additional Pod labels; selector labels cannot be overridden.
	podLabels: *{} | (timoniv1.#Labels & {
		"app.kubernetes.io/name"?:     _|_
		"app.kubernetes.io/instance"?: _|_
	})
	// Additional Pod annotations.
	podAnnotations: *{} | timoniv1.#Annotations

	// Registry credentials for the official image.
	imagePullSecrets: *[] | [...corev1.#LocalObjectReference]

	// Official upstream image shared by hbbs and hbbr.
	image!: timoniv1.#Image & {
		repository!: string & strings.MinRunes(1)
		tag!:        string & strings.MinRunes(1) & strings.MaxRunes(128) & !="latest" & !="stable" & !="main" & !="master"
		digest:      *"" | string
		pullPolicy:  *"IfNotPresent" | "Always" | "Never"
	}

	// Native rendezvous and relay configuration.
	server: {
		// Client-reachable relay endpoints, including port, e.g. relay.example.com:21117.
		relayServers: *[] | [...(string & strings.MinRunes(1) & =~"^[^\\s,]+:[0-9]+$")]
		// Force relay instead of attempting peer-to-peer hole punching.
		alwaysUseRelay: *false | bool
		// Rendezvous TCP/UDP base port; NAT is base-1 and WebSocket is base+2.
		rendezvousPort: *21116 | (int & >=1025 & <=65533)
		// Relay TCP base port; relay WebSocket is base+2.
		relayPort: *21117 | (int & >=1025 & <=65533)
	}

	// Native server identity supplied independently of release history.
	auth: {
		// Secret containing a matching native base64 Ed25519 private/public pair.
		existingSecret: *"" | string
		// Secret key containing the native base64 64-byte private key.
		privateKeyKey: *"id_ed25519" | (string & strings.MinRunes(1) & =~"^[A-Za-z0-9._-]+$")
		// Secret key containing the native base64 32-byte public key.
		publicKeyKey: *"id_ed25519.pub" | (string & strings.MinRunes(1) & =~"^[A-Za-z0-9._-]+$")
	}

	// Optional External Secrets Operator integration; install the operator separately.
	externalSecrets: {
		enabled:         *false | bool
		refreshInterval: *"1h" | string
		items:           *[] | [...#ExternalSecretItem]
	}

	// Optional WebSocket listeners for compatible clients; no web console is included.
	websocket: {
		enabled: *false | bool
	}

	// Gateway API routes (HTTPRoutes for WebSockets; TCPRoutes/UDPRoutes for native traffic).
	gatewayAPI: {
		enabled:    *false | bool
		httpRoutes: *[] | [...#HTTPRouteConfig]
		tcpRoutes:  *[] | [...#TCPRouteConfig]
		udpRoutes:  *[] | [...#UDPRouteConfig]
	}

	// Rendezvous process settings. Starts before hbbr as a native sidecar.
	hbbs: {
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"64Mi" | string
			}
			limits: {
				cpu:    *"1" | string
				memory: *"256Mi" | string
			}
		}
	}

	// Relay process settings; bandwidth and session count drive sizing.
	hbbr: {
		totalBandwidth:  *1024 | (int & >=1)
		singleBandwidth: *128 | (int & >=1)
		limitSpeed:      *32 | (int & >=1)
		resources: corev1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"64Mi" | string
			}
			limits: {
				cpu:    *"1" | string
				memory: *"256Mi" | string
			}
		}
	}

	// Dedicated account; RustDesk does not call the Kubernetes API.
	serviceAccount: {
		create:                       *true | bool
		name:                         *"" | string
		annotations:                  *{} | timoniv1.#Annotations
		automountServiceAccountToken: *false | bool
	}

	// Pod identity and volume ownership.
	podSecurityContext: corev1.#PodSecurityContext & {
		runAsNonRoot:        *true | bool
		runAsUser:           *1000 | int
		runAsGroup:          *1000 | int
		fsGroup:             *1000 | int
		fsGroupChangePolicy: *"OnRootMismatch" | "Always"
		seccompProfile: {
			type: *"RuntimeDefault" | string
		}
	}

	// Applied to both native server containers.
	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		readOnlyRootFilesystem:   *true | bool
		capabilities: {
			drop: *["ALL"] | [...string]
		}
	}

	// Native TCP/UDP Service.
	service: {
		type:                     *"ClusterIP" | "NodePort" | "LoadBalancer"
		annotations:              *{} | timoniv1.#Annotations
		externalTrafficPolicy:    *"Local" | "Cluster"
		ipFamilyPolicy:           *"" | "SingleStack" | "PreferDualStack" | "RequireDualStack"
		ipFamilies:               *[] | ([...("IPv4" | "IPv6")] & list.MaxItems(2) & list.UniqueItems())
		loadBalancerClass:        *"" | string
		loadBalancerSourceRanges: *[] | [...(string & strings.MinRunes(1))]
		nodePorts: {
			nat:           *0 | (int & >=1 & <=65535)
			rendezvous:    *0 | (int & >=1 & <=65535)
			rendezvousUdp: *0 | (int & >=1 & <=65535)
			relay:         *0 | (int & >=1 & <=65535)
			rendezvousWs:  *0 | (int & >=1 & <=65535)
			relayWs:       *0 | (int & >=1 & <=65535)
		}
	}

	// Retain SQLite peer identities and the native Ed25519 keypair together.
	persistence: {
		enabled:       *true | bool
		existingClaim: *"" | string
		storageClass:  *"" | string
		size:          *"1Gi" | (string & =~"^[1-9][0-9]*(Mi|Gi|Ti)$")
		accessModes:   *["ReadWriteOnce"] | ([...("ReadWriteOnce" | "ReadWriteOncePod" | "ReadWriteMany")] & list.MinItems(1) & list.UniqueItems())
		retain:        *true | bool
		annotations:   *{} | timoniv1.#Annotations
	}

	// TCP probe timing. The mandatory hbbs startup probe serializes key initialization.
	probes: *{
		startup: *(#ProbeTiming & {
			periodSeconds:    *5 | (int & >=1)
			timeoutSeconds:   *2 | (int & >=1)
			failureThreshold: *60 | (int & >=1)
		}) | null
		readiness: *(#ProbeTiming & {
			periodSeconds:    *5 | (int & >=1)
			timeoutSeconds:   *2 | (int & >=1)
			failureThreshold: *3 | (int & >=1)
		}) | null
		liveness: *(#ProbeTiming & {
			periodSeconds:    *20 | (int & >=1)
			timeoutSeconds:   *2 | (int & >=1)
			failureThreshold: *3 | (int & >=1)
		}) | null
	} | null

	// Shutdown grace period; active remote desktop sessions are interrupted on replacement.
	terminationGracePeriodSeconds: *30 | (int & >=1)

	// Scheduling settings.
	nodeSelector:              *{} | {[string]: string}
	tolerations:               *[] | [...corev1.#Toleration]
	affinity:                  *{} | corev1.#Affinity
	priorityClassName:         *"" | string
	topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]

	// -------------------------------------------------------------------------
	// Helper schemas
	// -------------------------------------------------------------------------

	#Trunc63: {
		#in:  string
		_len: len(strings.Runes(#in))
		_cut: [if _len > 63 {strings.SliceRunes(#in, 0, 63)}, #in][0]
		out:  strings.TrimSuffix(_cut, "-")
	}

	#ProbeTiming: {
		periodSeconds:    int & >=1
		timeoutSeconds:   int & >=1
		failureThreshold: int & >=1
	}

	#HTTPRouteParentRef: {
		group?:       string
		kind?:        string
		namespace?:   string
		name!:        string & strings.MinRunes(1)
		sectionName?: string
		port?:        int & >=1 & <=65535
	}

	#HTTPRouteRule: {
		matches?: [...{
			path?: {
				type?:  "Exact" | "PathPrefix" | "RegularExpression"
				value?: string
			}
			headers?: [...{
				type?:  "Exact" | "RegularExpression"
				name!:  string
				value!: string
			}]
			queryParams?: [...{
				type?:  "Exact" | "RegularExpression"
				name!:  string
				value!: string
			}]
			method?: string
			...
		}]
		filters?: [...{
			type!: string
			...
		}]
		backendRefs?: [...{
			group?:     string
			kind?:      string
			name!:      string & strings.MinRunes(1)
			namespace?: string
			port?:      int & >=1 & <=65535
			weight?:    int & >=0 & <=1000000
			...
		}]
		omitDefaultBackend?: *false | bool
	}

	#HTTPRouteConfig: {
		name?:        string
		component:    *"hbbs" | "hbbr"
		labels?:      timoniv1.#Labels
		annotations?: timoniv1.#Annotations
		parentRefs?:  [...#HTTPRouteParentRef]
		hostnames?:   [...string]
		rules?:       [...#HTTPRouteRule]
	}

	#L4RouteRule: {
		backendRefs?: [...{
			group?:     string
			kind?:      string
			name!:      string & strings.MinRunes(1)
			namespace?: string
			port?:      int & >=1 & <=65535
			weight?:    int & >=0 & <=1000000
			...
		}]
	}

	#TCPRouteConfig: {
		name?:        string
		component:    *"rendezvous" | "nat" | "relay"
		labels?:      timoniv1.#Labels
		annotations?: timoniv1.#Annotations
		parentRefs?:  [...#HTTPRouteParentRef]
		rules?:       [...#L4RouteRule]
	}

	#UDPRouteConfig: {
		name?:        string
		labels?:      timoniv1.#Labels
		annotations?: timoniv1.#Annotations
		parentRefs?:  [...#HTTPRouteParentRef]
		rules?:       [...#L4RouteRule]
	}

	#ExternalSecretItem: {
		name?:             string
		fullnameOverride?: string
		labels?:           timoniv1.#Labels
		annotations?:      timoniv1.#Annotations
		spec!: {
			refreshInterval?: string
			secretStoreRef?: {
				name?: string
				...
			}
			target?: {
				name?: string
				...
			}
			data?: [...{
				sourceRef?: {
					storeRef?: {
						name?: string
						...
					}
					generatorRef?: {
						name?: string
						...
					}
					...
				}
				...
			}]
			dataFrom?: [...{
				sourceRef?: {
					storeRef?: {
						name?: string
						...
					}
					generatorRef?: {
						name?: string
						...
					}
					...
				}
				...
			}]
			...
		}
	}

	// -------------------------------------------------------------------------
	// Derived naming & labels (mirroring templates/_helpers.tpl)
	// -------------------------------------------------------------------------

	_appName: (#Trunc63 & {
		#in: [if nameOverride != "" {nameOverride}, "rustdesk-server"][0]
	}).out

	_fullname: (#Trunc63 & {
		#in: [
			if fullnameOverride != "" {fullnameOverride},
			if strings.Contains(metadata.name, _appName) {metadata.name},
			"\(metadata.name)-\(_appName)",
		][0]
	}).out

	_selectorLabels: {
		"app.kubernetes.io/name":     _appName
		"app.kubernetes.io/instance": metadata.name
	}

	_labels: {
		"app.kubernetes.io/name":       _appName
		"app.kubernetes.io/instance":   metadata.name
		"app.kubernetes.io/version":    image.tag
		"app.kubernetes.io/managed-by": "timoni"
		"app.kubernetes.io/part-of":    "helmforge"
		for k, v in metadata.labels if k != "app.kubernetes.io/name" && k != "app.kubernetes.io/instance" && k != "app.kubernetes.io/version" && k != "app.kubernetes.io/managed-by" {
			(k): v
		}
		for k, v in commonLabels {
			(k): v
		}
	}

	_claimName: [if persistence.existingClaim != "" {persistence.existingClaim}, _fullname][0]

	_serviceAccountName: [
		if serviceAccount.create && serviceAccount.name != "" {serviceAccount.name},
		if serviceAccount.create {_fullname},
		if serviceAccount.name != "" {serviceAccount.name},
		"default",
	][0]

	// -------------------------------------------------------------------------
	// Cross-field validation (mirroring templates/_helpers.tpl & templates)
	// -------------------------------------------------------------------------

	// Native and derived NAT/WebSocket listener ports must not overlap.
	_listenerPorts: [
		server.rendezvousPort - 1,
		server.rendezvousPort,
		server.rendezvousPort + 2,
		server.relayPort,
		server.relayPort + 2,
	]
	_validateUniquePorts: list.UniqueItems() & _listenerPorts

	// HTTPRoute requires websocket.enabled=true.
	if gatewayAPI.enabled && len(gatewayAPI.httpRoutes) > 0 {
		_validateWebsocketEnabled: true & (websocket.enabled == true)
	}

	// Native private and public Secret keys must be distinct when existingSecret is set.
	if auth.existingSecret != "" {
		_validateDistinctSecretKeys: true & (auth.privateKeyKey != auth.publicKeyKey)
	}

	// persistence.existingClaim requires persistence.enabled=true.
	if !persistence.enabled {
		_validateNoExistingClaimWhenEphemeral: true & (persistence.existingClaim == "")
	}

	// gatewayAPI route effective resource names must be unique after truncation.
	if gatewayAPI.enabled {
		_httpRouteNames: [for r in gatewayAPI.httpRoutes {
			(#Trunc63 & {
				#in: [
					if r.name != _|_ {
						if r.name != "" {"\(_fullname)-\(r.name)"}
						if r.name == "" {_fullname}
					},
					_fullname,
				][0]
			}).out
		}]
		_validateUniqueHTTPRouteNames: list.UniqueItems() & _httpRouteNames

		_tcpRouteNames: [for r in gatewayAPI.tcpRoutes {
			(#Trunc63 & {
				#in: [
					if r.name != _|_ {
						if r.name != "" {"\(_fullname)-\(r.name)"}
						if r.name == "" {_fullname}
					},
					_fullname,
				][0]
			}).out
		}]
		_validateUniqueTCPRouteNames: list.UniqueItems() & _tcpRouteNames

		_udpRouteNames: [for r in gatewayAPI.udpRoutes {
			(#Trunc63 & {
				#in: [
					if r.name != _|_ {
						if r.name != "" {"\(_fullname)-\(r.name)"}
						if r.name == "" {_fullname}
					},
					_fullname,
				][0]
			}).out
		}]
		_validateUniqueUDPRouteNames: list.UniqueItems() & _udpRouteNames
	}

	// externalSecrets.items effective names must be unique and each item must define a source.
	if externalSecrets.enabled {
		_externalSecretNames: [for item in externalSecrets.items {
			(#Trunc63 & {
				#in: [
					if item.fullnameOverride != _|_ {
						if item.fullnameOverride != "" {item.fullnameOverride}
					},
					if item.name != _|_ {
						if item.name != "" {"\(_fullname)-\(item.name)"}
					},
					_fullname,
				][0]
			}).out
		}]
		_validateUniqueExternalSecretNames: list.UniqueItems() & _externalSecretNames

		_validateExternalSecretSources: [for item in externalSecrets.items {
			_refs: list.Concat([
				[if item.spec.secretStoreRef != _|_ {
					if item.spec.secretStoreRef.name != _|_ {
						if item.spec.secretStoreRef.name != "" {true}
					}
				}],
				[if item.spec.data != _|_ for d in item.spec.data if d.sourceRef != _|_ {
					if d.sourceRef.storeRef != _|_ {
						if d.sourceRef.storeRef.name != _|_ {
							if d.sourceRef.storeRef.name != "" {true}
						}
					}
				}],
				[if item.spec.data != _|_ for d in item.spec.data if d.sourceRef != _|_ {
					if d.sourceRef.generatorRef != _|_ {
						if d.sourceRef.generatorRef.name != _|_ {
							if d.sourceRef.generatorRef.name != "" {true}
						}
					}
				}],
				[if item.spec.dataFrom != _|_ for d in item.spec.dataFrom if d.sourceRef != _|_ {
					if d.sourceRef.storeRef != _|_ {
						if d.sourceRef.storeRef.name != _|_ {
							if d.sourceRef.storeRef.name != "" {true}
						}
					}
				}],
				[if item.spec.dataFrom != _|_ for d in item.spec.dataFrom if d.sourceRef != _|_ {
					if d.sourceRef.generatorRef != _|_ {
						if d.sourceRef.generatorRef.name != _|_ {
							if d.sourceRef.generatorRef.name != "" {true}
						}
					}
				}],
			])
			_hasStoreRef: true & (len(_refs) > 0)
		}]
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
			pvc: #PersistentVolumeClaim & {#config: config}
		}

		svc:    #Service & {#config: config}
		deploy: #Deployment & {#config: config}

		if config.gatewayAPI.enabled {
			for i, route in config.gatewayAPI.httpRoutes {
				"httproute-\(i)": #HTTPRoute & {
					#config: config
					#route:  route
				}
			}
			for i, route in config.gatewayAPI.tcpRoutes {
				"tcproute-\(i)": #TCPRoute & {
					#config: config
					#route:  route
				}
			}
			for i, route in config.gatewayAPI.udpRoutes {
				"udproute-\(i)": #UDPRoute & {
					#config: config
					#route:  route
				}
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
