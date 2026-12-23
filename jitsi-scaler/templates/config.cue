package templates

import (
	"list"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the Instance values.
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

	// The labels allows adding `metadata.labels` to all resources.
	// The `app.kubernetes.io/name` and `app.kubernetes.io/version` labels
	// are automatically generated and can't be overwritten.
	metadata: labels: timoniv1.#Labels

	// The annotations allows adding `metadata.annotations` to all resources.
	metadata: annotations?: timoniv1.#Annotations

	// Global settings
	global: {
		clusterDomain:  *"cluster.local" | string
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
	}

	// ServiceAccount configuration
	serviceAccount: {
		create:      *true | bool
		annotations: timoniv1.#Annotations
		name:        *"" | string
	}

	haproxy: {
		enabled:      *true | bool
		replicaCount: *2 | int & >0
		image: {
			repository: *"haproxy" | string
			tag:        *"3.4-alpine" | string
			pullPolicy: *"IfNotPresent" | string
			pullSecrets: [...]
		}
		service: {
			type:        *"ClusterIP" | string
			port:        *8080 | int & >0 & <=65535
			annotations: timoniv1.#Annotations
		}
		servicePeers: {
			port: *8090 | int & >0 & <=65535
		}
		backend: {
			port: *8000 | int
		}
		gateway: {
			enabled:          *false | bool
			gatewayClassName: *"envoy-gateway-class" | string
			annotations:      timoniv1.#Annotations
			parentRefs: *[
				{
					name:      "shared-gtw"
					namespace: "evocloud-ns"
				},
			] | [...{
				name:       string
				namespace?: string
			}]
			hostnames: *["jitsi.local"] | [...string]
			paths: *["/"] | [...string]
			tls: {
				enabled:    *false | bool
				secretName: *"jitsi-web-tls" | string
			}
		}
		livenessProbe: {
			httpGet: {
				path: *"/" | string
				port: *8080 | int | string
			}
		}
		readinessProbe: {
			httpGet: {
				path: *"/" | string
				port: *8080 | int | string
			}
		}
		affinity?: {...}
		annotations:                  timoniv1.#Annotations
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		extraVolumes: [...]
		extraVolumeMounts: [...]
		hostAliases: [...]
		labels: timoniv1.#Labels
		nodeSelector: {[string]: string}
		resources:      timoniv1.#ResourceRequirements
		podAnnotations: timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podSecurityContext: {
			fsGroup: *1000 | int
		}
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: {
				drop: *["ALL"] | [...string]
				add?: [...string]
			}
			privileged:             *false | bool
			readOnlyRootFilesystem: *true | bool
			runAsGroup:             *1000 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *1000 | int
			seccompProfile: {
				type: *"RuntimeDefault" | string
			}
		}
		tolerations: [...]
	}

	jitsiDefaults: {
		publicURL: *"" | string
		turnHost:  *"" | string
		tz:        *"UTC" | string
		image: {
			tag:        *"stable-11653" | string
			pullPolicy: *"IfNotPresent" | string
		}
		websockets: xmpp: enabled: *true | bool
		prosody: {
			image: {
				repository: *"ghcr.io/jitsi/prosody" | string
				tag:        *"" | string
				pullPolicy: *"" | string
			}
			...
		}
		jicofo: {
			image: {
				repository: *"ghcr.io/jitsi/jicofo" | string
				tag:        *"" | string
				pullPolicy: *"" | string
			}
			...
		}
		web: {
			image: {
				repository: *"ghcr.io/jitsi/web" | string
				tag:        *"" | string
				pullPolicy: *"" | string
			}
			gateway: enabled: *false | bool
			ingress: enabled: *false | bool
			...
		}
		octo: enabled: *true | bool
		...
	}

	jvbDefaults: {
		replicaCount:  *1 | int & >0
		portRangeSize: *2 | int & >0
		image: {
			repository: *"ghcr.io/jitsi/jvb" | string
			tag:        *"" | string
			pullPolicy: *"" | string
		}
		useHostPort: *true | bool
		service: enabled: *false | bool
		...
	}

	shard0: #JitsiShardConfig & {
		enabled: *true | bool
		jvb: UDPPort: *10000 | int
	}
	shard1: #JitsiShardConfig & {
		enabled: *true | bool
		jvb: UDPPort: *10100 | int
	}
	shard2: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10200 | int
	}
	shard3: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10300 | int
	}
	shard4: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10400 | int
	}
	shard5: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10500 | int
	}
	shard6: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10600 | int
	}
	shard7: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10700 | int
	}
	shard8: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10800 | int
	}
	shard9: #JitsiShardConfig & {
		enabled: *false | bool
		jvb: UDPPort: *10900 | int
	}

	test: {
		enabled: *false | bool
		image: {
			repository: string | *"curlimages/curl"
			tag:        string | *"latest"
			pullPolicy: "Always" | "IfNotPresent" | "Never" | *"IfNotPresent"
		}
	}
}

// #JitsiShardConfig merges jitsi-meet (v3.15.0) defaults with per-shard overrides.
#JitsiShardConfig: {
	enabled:      bool
	publicURL:    *"" | string
	turnHost:     *"" | string
	tz:           *"UTC" | string
	enableAuth:   *false | bool
	enableGuests: *true | bool
	extraCommonEnvs: {[string]: string}
	image: {
		tag:        *"stable-11653" | string
		pullPolicy: *"IfNotPresent" | string
	}
	imagePullSecrets: [...]
	xmpp: {
		domain:            *"meet.jitsi" | string
		authDomain:        *"" | string
		mucDomain:         *"" | string
		internalMucDomain: *"" | string
		guestDomain:       *"" | string
		hiddenDomain:      *"" | string
	}
	websockets: xmpp: enabled: *true | bool
	octo: enabled: *true | bool

	prosody: {
		image: {
			repository: *"ghcr.io/jitsi/prosody" | string
			tag:        *"" | string
			pullPolicy: *"" | string
		}
		service: {
			type: *"ClusterIP" | string
			ports: {
				"bosh-insecure":  *5280 | int
				"bosh-secure":    *5281 | int
				"xmpp-c2s":       *5222 | int
				"xmpp-s2s":       *5269 | int
				"xmpp-component": *5347 | int
			}
			annotations: timoniv1.#Annotations
		}
		jwt: {
			secret:             *"" | string
			existingSecretName: *"" | string
		}
		persistence: {
			enabled:          *false | bool
			size:             *"3G" | string
			existingClaim:    *"" | string
			storageClassName: *"" | string
		}
		livenessProbe: {
			httpGet: {
				path: *"/http-bind" | string
				port: *"bosh-insecure" | int | string
			}
			periodSeconds: *10 | int
		}
		readinessProbe: {
			httpGet: {
				path: *"/http-bind" | string
				port: *"bosh-insecure" | int | string
			}
			periodSeconds: *10 | int
		}
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		labels:         timoniv1.#Labels
		annotations:    timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
		podSecurityContext: fsGroup: *1000 | int
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: drop: *["ALL"] | [...string]
			privileged:             *false | bool
			readOnlyRootFilesystem: *true | bool
			runAsGroup:             *1000 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *1000 | int
			seccompProfile: type: *"RuntimeDefault" | string
		}
		nodeSelector: {[string]: string}
		tolerations: [...]
		affinity?: {...}
	}

	jicofo: {
		image: {
			repository: *"ghcr.io/jitsi/jicofo" | string
			tag:        *"" | string
			pullPolicy: *"" | string
		}
		xmpp: {
			password:           *"changeme-jicofo" | string
			existingSecretName: *"" | string
		}
		livenessProbe: {
			tcpSocket: port: *"http" | int | string
			periodSeconds: *10 | int
		}
		readinessProbe: {
			tcpSocket: port: *"http" | int | string
			periodSeconds: *10 | int
		}
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		labels:         timoniv1.#Labels
		annotations:    timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"256Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
		podSecurityContext: fsGroup: *1000 | int
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: drop: *["ALL"] | [...string]
			privileged:             *false | bool
			readOnlyRootFilesystem: *true | bool
			runAsGroup:             *1000 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *1000 | int
			seccompProfile: type: *"RuntimeDefault" | string
		}
		nodeSelector: {[string]: string}
		tolerations: [...]
		affinity?: {...}
	}

	jvb: {
		replicaCount:   *1 | int & >0
		portRangeSize:  *2 | int & >0
		UDPPort:        int & >0 & <=65535
		useHostPort:    *true | bool
		useHostNetwork: *false | bool
		useNodeIP:      *false | bool
		publicIPs: [...string]
		breweryMuc:                    *"jvbbrewery" | string
		disableStun:                   *false | bool
		useInternalStun:               *false | bool
		stunServers:                   *"meet-jit-si-turnrelay.jitsi.net:443" | string
		terminationGracePeriodSeconds: *7200 | int
		image: {
			repository: *"ghcr.io/jitsi/jvb" | string
			tag:        *"" | string
			pullPolicy: *"" | string
		}
		xmpp: {
			user:               *"jvb" | string
			password:           *"changeme-jvb" | string
			existingSecretName: *"" | string
		}
		service: {
			enabled:               *false | bool
			type:                  *"ClusterIP" | string
			externalTrafficPolicy: *"Cluster" | string
			externalIPs: [...string]
			annotations: timoniv1.#Annotations
		}
		livenessProbe: {
			httpGet: {
				path: *"/about/health" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		readinessProbe: {
			httpGet: {
				path: *"/about/health" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		labels:         timoniv1.#Labels
		annotations:    timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"200m" | string
				memory: *"512Mi" | string
			}
			limits: {
				cpu:    *"1000m" | string
				memory: *"1Gi" | string
			}
		}
		podSecurityContext: fsGroup: *1000 | int
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: drop: *["ALL"] | [...string]
			privileged:             *false | bool
			readOnlyRootFilesystem: *true | bool
			runAsGroup:             *1000 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *1000 | int
			seccompProfile: type: *"RuntimeDefault" | string
		}
		nodeSelector: {[string]: string}
		tolerations: [...]
		affinity?: {...}
	}

	web: {
		replicaCount: *1 | int & >0
		httpRedirect: *false | bool
		resolverIP:   *"" | string
		image: {
			repository: *"ghcr.io/jitsi/web" | string
			tag:        *"" | string
			pullPolicy: *"" | string
		}
		service: {
			type: *"ClusterIP" | string
			port: *8000 | int & >0 & <=65535
			externalIPs: [...string]
			annotations: timoniv1.#Annotations
		}
		gateway: enabled: *false | bool
		ingress: enabled: *false | bool
		livenessProbe: {
			httpGet: {
				path: *"/" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		readinessProbe: {
			httpGet: {
				path: *"/" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		labels:         timoniv1.#Labels
		annotations:    timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
		podSecurityContext: fsGroup: *1000 | int
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: drop: *["ALL"] | [...string]
			privileged:             *false | bool
			readOnlyRootFilesystem: *true | bool
			runAsGroup:             *1000 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *1000 | int
			seccompProfile: type: *"RuntimeDefault" | string
		}
		nodeSelector: {[string]: string}
		tolerations: [...]
		affinity?: {...}
	}

	coturn: {
		enabled:      *false | bool
		replicaCount: *1 | int & >0
		image: {
			repository: *"coturn/coturn" | string
			tag:        *"4.19.1" | string
			pullPolicy: *"" | string
		}
		initContainers: busybox: image: *"busybox:1.38.0" | string
		staticAuth: {
			secret:             *"changeme-coturn" | string
			existingSecretName: *"" | string
		}
		service: {
			type:                          *"LoadBalancer" | string
			allocateLoadBalancerNodePorts: *true | bool
			ports: {
				turn:  *443 | int
				turns: *443 | int
			}
			annotations: timoniv1.#Annotations
		}
		turns: {
			enabled: *false | bool
			relayPortRange: {
				min: *50000 | int
				max: *54999 | int
			}
			certificate: {
				create: *true | bool
				issuerRef: {
					name:  *"letsencrypt-prod" | string
					kind:  *"ClusterIssuer" | string
					group: *"cert-manager.io" | string
				}
				existingSecretName: *"" | string
				acmeProxy: {
					enabled:    *false | bool
					target:     *"traefik.traefik.svc.cluster.local" | string
					targetPort: *80 | int
				}
			}
		}
		allowedPeerIPs: [...string]
		livenessProbe: {
			tcpSocket: port: *"tcp-turn" | int | string
			periodSeconds: *10 | int
		}
		readinessProbe: {
			tcpSocket: port: *"tcp-turn" | int | string
			periodSeconds: *10 | int
		}
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		labels:         timoniv1.#Labels
		annotations:    timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
		podSecurityContext: fsGroup: *1000 | int
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: {
				drop: *["ALL"] | [...string]
				add: *["NET_BIND_SERVICE"] | [...string]
			}
			privileged:             *false | bool
			readOnlyRootFilesystem: *true | bool
			runAsGroup:             *1000 | int
			runAsNonRoot:           *true | bool
			runAsUser:              *1000 | int
			seccompProfile: type: *"RuntimeDefault" | string
		}
		nodeSelector: {[string]: string}
		tolerations: [...]
		affinity?: {...}
	}

	excalidraw: {
		enabled: *false | bool
		image: {
			repository: *"jitsi/excalidraw-backend" | string
			tag:        *"2026.10.0" | string
			pullPolicy: *"" | string
		}
		service: {
			type:        *"ClusterIP" | string
			port:        *9002 | int
			annotations: timoniv1.#Annotations
		}
		livenessProbe: {
			httpGet: {
				path: *"/" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		readinessProbe: {
			httpGet: {
				path: *"/" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		labels:         timoniv1.#Labels
		annotations:    timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
		podSecurityContext: {...}
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: drop: *["ALL"] | [...string]
			privileged: *false | bool
			seccompProfile: type: *"RuntimeDefault" | string
		}
		nodeSelector: {[string]: string}
		tolerations: [...]
		affinity?: {...}
	}

	etherpad: {
		enabled: *false | bool
		image: {
			repository: *"etherpad/etherpad" | string
			tag:        *"3.3.22" | string
			pullPolicy: *"" | string
		}
		service: {
			type:        *"ClusterIP" | string
			port:        *9001 | int
			annotations: timoniv1.#Annotations
		}
		livenessProbe: {
			httpGet: {
				path: *"/" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		readinessProbe: {
			httpGet: {
				path: *"/" | string
				port: *"http" | int | string
			}
			periodSeconds: *10 | int
		}
		automountServiceAccountToken: *false | bool
		extraEnvs: {[string]: string}
		labels:         timoniv1.#Labels
		annotations:    timoniv1.#Annotations
		podLabels:      timoniv1.#Labels
		podAnnotations: timoniv1.#Annotations
		resources: timoniv1.#ResourceRequirements & {
			requests: {
				cpu:    *"100m" | string
				memory: *"128Mi" | string
			}
			limits: {
				cpu:    *"500m" | string
				memory: *"512Mi" | string
			}
		}
		podSecurityContext: {...}
		securityContext: {
			allowPrivilegeEscalation: *false | bool
			capabilities: drop: *["ALL"] | [...string]
			privileged: *false | bool
			seccompProfile: type: *"RuntimeDefault" | string
		}
		nodeSelector: {[string]: string}
		tolerations: [...]
		affinity?: {...}
	}
	...
}

// #JitsiShard renders a complete jitsi-meet subchart stack for a single shard.
#JitsiShard: {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	let cfg = #config
	let sName = #shardName
	let sCfg = #shard

	objects: {
		"\(sName)-sa": #ShardServiceAccount & {
			#config:    cfg
			#shardName: sName
		}
		"\(sName)-common-cm": #ShardCommonConfigMap & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		"\(sName)-prosody-cm": #ShardProsodyConfigMap & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		if sCfg.coturn.enabled {
			"\(sName)-prosody-coturn-cm": #ShardProsodyCoturnConfigMap & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
		if sCfg.prosody.jwt.secret != "" && sCfg.prosody.jwt.existingSecretName == "" {
			"\(sName)-prosody-secret": #ShardProsodySecret & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
		"\(sName)-prosody-svc": #ShardProsodyService & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		"\(sName)-prosody-sts": #ShardProsodyStatefulSet & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		if sCfg.jicofo.xmpp.existingSecretName == "" {
			"\(sName)-jicofo-secret": #ShardJicofoSecret & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
		"\(sName)-jicofo-cm": #ShardJicofoConfigMap & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		"\(sName)-jicofo-dep": #ShardJicofoDeployment & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		if sCfg.jvb.xmpp.existingSecretName == "" {
			"\(sName)-jvb-secret": #ShardJVBSecret & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
		"\(sName)-jvb-cm": #ShardJVBConfigMap & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		if sCfg.jvb.service.enabled && !sCfg.jvb.useHostPort && !sCfg.jvb.useHostNetwork {
			"\(sName)-jvb-svc": #ShardJVBService & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
		for jvbIdx in list.Range(0, sCfg.jvb.portRangeSize, 1) {
			"\(sName)-jvb-dep-\(jvbIdx)": #ShardJVBDeployment & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
				#jvbIndex:  jvbIdx
			}
		}
		"\(sName)-web-cm": #ShardWebConfigMap & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		"\(sName)-web-svc": #ShardWebService & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		"\(sName)-web-dep": #ShardWebDeployment & {
			#config:    cfg
			#shardName: sName
			#shard:     sCfg
		}
		if sCfg.coturn.enabled {
			if sCfg.coturn.turns.enabled && sCfg.coturn.turns.certificate.create {
				"\(sName)-coturn-cert": #ShardCoturnCertificate & {
					#config:    cfg
					#shardName: sName
					#shard:     sCfg
				}
			}
			if sCfg.coturn.staticAuth.existingSecretName == "" {
				"\(sName)-coturn-secret": #ShardCoturnSecret & {
					#config:    cfg
					#shardName: sName
					#shard:     sCfg
				}
			}
			"\(sName)-coturn-cm": #ShardCoturnConfigMap & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
			"\(sName)-coturn-configs-cm": #ShardCoturnConfigsConfigMap & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
			"\(sName)-coturn-svc": #ShardCoturnService & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
			"\(sName)-coturn-dep": #ShardCoturnDeployment & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
		if sCfg.excalidraw.enabled {
			"\(sName)-excalidraw-cm": #ShardExcalidrawConfigMap & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
			"\(sName)-excalidraw-svc": #ShardExcalidrawService & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
			"\(sName)-excalidraw-dep": #ShardExcalidrawDeployment & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
		if sCfg.etherpad.enabled {
			"\(sName)-etherpad-cm": #ShardEtherpadConfigMap & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
			"\(sName)-etherpad-svc": #ShardEtherpadService & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
			"\(sName)-etherpad-dep": #ShardEtherpadDeployment & {
				#config:    cfg
				#shardName: sName
				#shard:     sCfg
			}
		}
	}
}

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.haproxy.enabled && config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}
		if config.haproxy.enabled {
			haproxyCM: #HAProxyConfigMap & {#config: config}
			haproxySvc: #HAProxyService & {#config: config}
			haproxyPeersSvc: #HAProxyPeersService & {#config: config}
			haproxySts: #HAProxyStatefulSet & {
				#config: config
				#cmData: haproxyCM.data
			}
			if config.haproxy.gateway.enabled {
				haproxyHTTPRoute: #HAProxyHTTPRoute & {#config: config}
			}
		}
		if config.shard0.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard0", #shard: config.shard0}).objects {
				"\(k)": v
			}
		}
		if config.shard1.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard1", #shard: config.shard1}).objects {
				"\(k)": v
			}
		}
		if config.shard2.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard2", #shard: config.shard2}).objects {
				"\(k)": v
			}
		}
		if config.shard3.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard3", #shard: config.shard3}).objects {
				"\(k)": v
			}
		}
		if config.shard4.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard4", #shard: config.shard4}).objects {
				"\(k)": v
			}
		}
		if config.shard5.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard5", #shard: config.shard5}).objects {
				"\(k)": v
			}
		}
		if config.shard6.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard6", #shard: config.shard6}).objects {
				"\(k)": v
			}
		}
		if config.shard7.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard7", #shard: config.shard7}).objects {
				"\(k)": v
			}
		}
		if config.shard8.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard8", #shard: config.shard8}).objects {
				"\(k)": v
			}
		}
		if config.shard9.enabled {
			for k, v in (#JitsiShard & {#config: config, #shardName: "shard9", #shard: config.shard9}).objects {
				"\(k)": v
			}
		}
	}

	tests: {}
}
