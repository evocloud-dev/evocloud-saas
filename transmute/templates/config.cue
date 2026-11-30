// SPDX-License-Identifier: Apache-2.0

package templates

import (
	"list"
	"strings"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the Transmute Timoni module,
// mirroring the Transmute Helm chart values and validation rules.
#Config: {
	// The kubeVersion is set at apply-time via timoni.cue.
	kubeVersion!: string
	// Enforce a minimum Kubernetes version of 1.26.
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.26.0"}

	// The moduleVersion is set from the user-supplied module version.
	moduleVersion!: string

	// Global values reserved for parent charts / bundles (mirrors Helm global).
	global: {...}

	// Optional name overrides (mirrors Helm nameOverride / fullnameOverride).
	nameOverride:     *"" | string
	fullnameOverride: *"" | string

	// Common labels added to every resource (mirrors Helm commonLabels).
	commonLabels: *{} | timoniv1.#Labels

	// Kubernetes metadata common to all resources.
	metadata: timoniv1.#Metadata & {#Version: moduleVersion}
	metadata: labels: timoniv1.#Labels & {
		"app.kubernetes.io/instance":  metadata.name
		"app.kubernetes.io/component": "app"
		"app.kubernetes.io/part-of":   "helmforge"
		if commonLabels != _|_ {
			commonLabels
		}
	}
	metadata: annotations?: timoniv1.#Annotations

	// Selector labels for Deployment, Service, and NetworkPolicy.
	selector: timoniv1.#Selector & {#Name: metadata.name}
	selector: labels: {
		"app.kubernetes.io/instance":  metadata.name
		"app.kubernetes.io/component": "app"
	}

	// Transmute stores its users, jobs, uploads and outputs in one local data
	// directory backed by SQLite. Horizontal replicas are intentionally unsupported.
	replicaCount: 1

	// Container image configuration. Defaults are set in images.cue.
	image!: timoniv1.#Image & {
		repository: strings.MinRunes(1)
		tag:        strings.MinRunes(1) & !="latest" & !="edge" & !="main" & !="master"
	}

	// Secrets for pulling images from private registries.
	imagePullSecrets: *[] | [...corev1.#LocalObjectReference & {name: strings.MinRunes(1)}]

	// ServiceAccount settings.
	serviceAccount: {
		create:                       *true | bool
		annotations?:                 timoniv1.#Annotations
		name:                         *"" | string
		automountServiceAccountToken: *false | bool
	}

	// Pod metadata additions.
	podAnnotations?: timoniv1.#Annotations
	podLabels?:      timoniv1.#Labels

	// Pod security context.
	podSecurityContext: corev1.#PodSecurityContext & {
		fsGroup:      *1000 | int & >=0
		runAsNonRoot: *true | bool
		runAsUser:    *1000 | int & >=0
		runAsGroup:   *1000 | int & >=0
		seccompProfile: {
			type: *"RuntimeDefault" | string
		}
	}

	// Container security context.
	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		readOnlyRootFilesystem:   *true | bool
		runAsNonRoot:             *true | bool
		runAsUser:                *1000 | int & >=0
		runAsGroup:               *1000 | int & >=0
		capabilities: {
			drop: *["ALL"] | [...string]
		}
	}

	// Container ports.
	containerPorts: {
		http: *8080 | int & >=1 & <=65535
	}

	// Kubernetes Service configuration.
	service: {
		type:            *"ClusterIP" | "NodePort" | "LoadBalancer"
		port:            *8080 | int & >=1 & <=65535
		annotations?:    timoniv1.#Annotations
		ipFamilyPolicy?: "SingleStack" | "PreferDualStack" | "RequireDualStack"
		ipFamilies?:     [..."IPv4" | "IPv6"] & list.MaxItems(2) & list.UniqueItems()
	}

	// Application runtime configuration.
	config: {
		appUrl:                         *"" | string
		dataDir:                        *"/app/data" | string & strings.MinRunes(1)
		conversionWorkerConcurrency:    *5 | int & >=1
		conversionJobStaleAfterMinutes: *60 | int & >=1
		compressionWorkerConcurrency:   *5 | int & >=1
		invalidatePdfDigitalSignatures: *false | bool
		maxChunkSize:                   *0 | int & >=0
		allowUnauthenticated:           *false | bool
		domainAuthConfigPath:           *"" | string
	}

	// Authentication settings.
	auth: {
		secretKey:                *"" | (string & strings.MinRunes(32))
		existingSecret:           *"" | string
		secretKeyKey:             *"AUTH_SECRET_KEY" | string & strings.MinRunes(1)
		algorithm:                *"HS256" | string & strings.MinRunes(1)
		accessTokenExpireMinutes: *60 | int & >=1
	}

	// OpenID Connect (OIDC) Single Sign-On configuration.
	oidc: {
		enabled:         *false | bool
		issuerUrl:       *"" | string
		internalUrl:     *"" | string
		clientId:        *"" | string
		clientSecret:    *"" | string
		clientSecretKey: *"OIDC_CLIENT_SECRET" | string & strings.MinRunes(1)
		displayName:     *"SSO" | string & strings.MinRunes(1)
		usernameClaim:   *"preferred_username" | string & strings.MinRunes(1)
		autoCreateUsers: *true | bool
		autoLaunch:      *false | bool
	}

	// Gateway API HTTPRoute configuration.
	gatewayAPI: {
		enabled: *false | bool
		httpRoutes: *[] | [...{
			name:         *"" | string
			labels?:      timoniv1.#Labels
			annotations?: timoniv1.#Annotations
			parentRefs:   *[] | [...{...}]
			hostnames:    *[] | [...string]
			rules: *[] | [...{
				matches:            *[] | [...{...}]
				filters:            *[] | [...{...}]
				timeouts?:          {...}
				backendRefs:        *[] | [...{...}]
				omitDefaultBackend: *false | bool
			}]
		}]
	}

	// Container resource requirements.
	resources: corev1.#ResourceRequirements & {
		limits: {
			memory: *"2Gi" | string
			...
		}
		requests: {
			cpu:    *"200m" | string
			memory: *"256Mi" | string
			...
		}
	}

	// Liveness probe configuration.
	livenessProbe: corev1.#Probe & {
		httpGet: {
			path: *"/api/health/live" | string
			port: *"http" | string | int
		}
		initialDelaySeconds: *15 | int & >=0
		periodSeconds:       *20 | int & >=0
		timeoutSeconds:      *5 | int & >=0
		failureThreshold:    *3 | int & >=0
	}

	// Readiness probe configuration.
	readinessProbe: corev1.#Probe & {
		httpGet: {
			path: *"/api/health/ready" | string
			port: *"http" | string | int
		}
		initialDelaySeconds: *5 | int & >=0
		periodSeconds:       *10 | int & >=0
		timeoutSeconds:      *5 | int & >=0
		failureThreshold:    *3 | int & >=0
	}

	// Startup probe configuration.
	startupProbe: corev1.#Probe & {
		httpGet: {
			path: *"/api/health/ready" | string
			port: *"http" | string | int
		}
		initialDelaySeconds: *5 | int & >=0
		periodSeconds:       *10 | int & >=0
		timeoutSeconds:      *5 | int & >=0
		failureThreshold:    *30 | int & >=0
	}

	// Persistent storage configuration. Transmute v2 requires persistence enabled.
	persistence: {
		enabled:       true
		accessModes:   *["ReadWriteOnce"] | [...corev1.#PersistentVolumeAccessMode] & list.MinItems(1)
		size:          *"20Gi" | string & =~"^[0-9]+(Ei|Pi|Ti|Gi|Mi|Ki)$"
		storageClass:  *"" | string
		annotations?:  timoniv1.#Annotations
		mountPath:     *"/app/data" | string & strings.MinRunes(1)
		existingClaim: *"" | string
	}

	// External Secrets Operator (ESO) integration.
	externalSecrets: {
		enabled:         *false | bool
		apiVersion:      *"external-secrets.io/v1" | "external-secrets.io/v1beta1"
		refreshInterval: *"1h" | string & strings.MinRunes(1)
		items: *[] | [...{
			name:             *"" | string
			fullnameOverride: *"" | string
			labels?:          timoniv1.#Labels
			annotations?:     timoniv1.#Annotations
			spec: {
				refreshInterval?: string
				secretStoreRef?: {
					name:  string & strings.MinRunes(1)
					kind?: string
				}
				target?: {
					name?: string
					...
				}
				data?:     [...{...}]
				dataFrom?: [...{...}]
				...
			}
		}]
	}

	// Additional container environment variables and mounts.
	env:          *[] | [...corev1.#EnvVar]
	envFrom:      *[] | [...corev1.#EnvFromSource]
	volumeMounts: *[] | [...corev1.#VolumeMount]
	volumes:      *[] | [...corev1.#Volume]

	// Pod scheduling and lifecycle settings.
	nodeSelector:                  *{} | {[string]: string}
	tolerations:                   *[] | [...corev1.#Toleration]
	affinity:                      *{} | corev1.#Affinity
	topologySpreadConstraints:     *[] | [...corev1.#TopologySpreadConstraint]
	priorityClassName:             *"" | string
	terminationGracePeriodSeconds: *30 | int & >=0

	// Cross-field validation rules mirroring Helm templates/_helpers.tpl.
	config: dataDir: persistence.mountPath

	if gatewayAPI.enabled {
		gatewayAPI: httpRoutes: list.MinItems(1)
	}

	if externalSecrets.enabled {
		externalSecrets: items: list.MinItems(1)
	}

	if oidc.enabled {
		config: appUrl: strings.MinRunes(1)
		oidc: {
			issuerUrl: strings.MinRunes(1)
			clientId:  strings.MinRunes(1)
			if auth.existingSecret == "" {
				clientSecret: strings.MinRunes(1)
			}
			if oidc.clientSecret != "" {
				clientSecretKey: !=auth.secretKeyKey
			}
		}
	}

	// Derived resource names mirroring Helm helpers.
	_serviceAccountName: string & {
		if serviceAccount.create {
			if serviceAccount.name != "" {
				serviceAccount.name
			}
			if serviceAccount.name == "" {
				metadata.name
			}
		}
		if !serviceAccount.create {
			if serviceAccount.name != "" {
				serviceAccount.name
			}
			if serviceAccount.name == "" {
				"default"
			}
		}
	}

	_secretName: string & {
		if auth.existingSecret != "" {
			auth.existingSecret
		}
		if auth.existingSecret == "" {
			"\(metadata.name)-auth"
		}
	}

	_claimName: string & {
		if persistence.existingClaim != "" {
			persistence.existingClaim
		}
		if persistence.existingClaim == "" {
			metadata.name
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

		svc: #Service & {#config: config}

		if config.persistence.enabled && config.persistence.existingClaim == "" {
			pvc: #PersistentVolumeClaim & {#config: config}
		}

		if config.auth.existingSecret == "" {
			secret: #Secret & {#config: config}
		}

		deploy: #Deployment & {#config: config}

		if config.gatewayAPI.enabled {
			for idx, route in config.gatewayAPI.httpRoutes {
				"httproute-\(idx)": #HTTPRoute & {
					#config: config
					#route:  route
					#index:  idx
				}
			}
		}

		if config.externalSecrets.enabled {
			for idx, item in config.externalSecrets.items {
				"externalsecret-\(idx)": #ExternalSecret & {
					#config: config
					#item:   item
					#index:  idx
				}
			}
		}
	}
}
