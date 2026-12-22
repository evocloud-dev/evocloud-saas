package templates

import (
	"strings"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

// Config defines the schema and defaults for the xyOps Instance values.
#Config: {
	// The kubeVersion is a required field, set at apply-time
	// via timoni.cue by querying the user's Kubernetes API.
	kubeVersion!: string
	// Using the kubeVersion you can enforce a minimum Kubernetes minor version.
	clusterVersion: timoniv1.#SemVer & {#Version: kubeVersion, #Minimum: "1.26.0"}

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
	metadata: labels: timoniv1.#Labels & {
		"app.kubernetes.io/instance": metadata.name
	}
	if commonLabels != _|_ {
		for k, v in commonLabels {
			metadata: labels: (k): v
		}
	}

	// The annotations allows adding `metadata.annotations` to all resources.
	metadata: annotations?: timoniv1.#Annotations
	if len(commonAnnotations) > 0 {
		for k, v in commonAnnotations {
			metadata: annotations: (k): v
		}
	}

	// The selector allows adding label selectors to Deployments and Services.
	// The `app.kubernetes.io/name` label selector is automatically generated
	// from the instance name and can't be overwritten.
	selector: timoniv1.#Selector & {#Name: metadata.name}
	selector: labels: "app.kubernetes.io/instance": metadata.name

	// Global settings
	global: *{...} | {[string]: _}

	// Overrides
	nameOverride:     *"" | string
	fullnameOverride: *"" | string
	commonLabels: *{...} | {[string]: string}
	commonAnnotations: *{} | timoniv1.#Annotations

	// Container image configuration
	image!: timoniv1.#Image
	imagePullSecrets: *[] | [...corev1.#LocalObjectReference]

	// xyOps application configuration
	xyops: {
		port:          *5522 | int & >0 & <=65535
		httpsEnabled:  *false | bool
		httpsPort:     *5523 | int & >0 & <=65535
		baseUrl:       *"http://localhost:5522" | string
		hostname:      *"" | string
		masters:       *"" | string
		xysatLocal:    *true | bool
		emailFrom:     *"admin@localhost" | string
		smtpHost:      *"localhost" | string
		smtpPort:      *25 | int & >0 & <=65535
		timezone:      *"UTC" | string
		nodeMaxMemory: *768 | int & >=128
		extraEnv: *[] | [...corev1.#EnvVar]
	}

	// Secret configuration for xyOps session/cluster encryption
	secret: {
		create:         *true | bool
		value:          *"" | string
		existingSecret: *"" | string
	}

	// Persistence for /opt/xyops/data
	persistence: {
		enabled:      *true | bool
		size:         *"5Gi" | string
		storageClass: *"" | string
		accessModes: *["ReadWriteOnce"] | [...string]
		existingClaim: *"" | string
	}

	// ServiceAccount configuration
	serviceAccount: {
		create: *true | bool
		name:   *"" | string
		annotations: *{} | timoniv1.#Annotations
		automountServiceAccountToken: *false | bool
	}

	// Service configuration
	service: {
		type:      *"ClusterIP" | corev1.#ServiceType
		port:      *80 | int & >0 & <=65535
		httpsPort: *443 | int & >0 & <=65535
		annotations: *{} | timoniv1.#Annotations
	}

	// Gateway API HTTPRoute configuration
	httpRoute: {
		enabled: *false | bool
		annotations: *{} | timoniv1.#Annotations
		parentRefs: *[
			{
				name:      "shared-gtw"
				namespace: "evocloud-ns"
			},
		] | [...{
			name:         string
			namespace?:   string
			group?:       string
			kind?:        string
			sectionName?: string
			port?:        int
		}]
		hostnames: *[] | [...string]
		matches: *[
			{
				path: {
					type:  *"PathPrefix" | "Exact" | "RegularExpression"
					value: *"/" | string
				}
			},
		] | [...]
		filters: *[] | [...]
	}

	// Probes configuration
	probes: {
		startup: {
			enabled:             *true | bool
			initialDelaySeconds: *5 | int & >=0
			periodSeconds:       *5 | int & >0
			timeoutSeconds:      *3 | int & >0
			failureThreshold:    *30 | int & >0
		}
		liveness: {
			enabled:             *true | bool
			initialDelaySeconds: *0 | int & >=0
			periodSeconds:       *15 | int & >0
			timeoutSeconds:      *5 | int & >0
			failureThreshold:    *3 | int & >0
		}
		readiness: {
			enabled:             *true | bool
			initialDelaySeconds: *0 | int & >=0
			periodSeconds:       *10 | int & >0
			timeoutSeconds:      *5 | int & >0
			failureThreshold:    *3 | int & >0
		}
	}

	// Resources and Security
	resources: corev1.#ResourceRequirements & {
		requests: {
			cpu:    *"100m" | string
			memory: *"256Mi" | string
		}
		limits: {
			cpu:    *"1000m" | string
			memory: *"1Gi" | string
		}
	}
	podSecurityContext: *{} | corev1.#PodSecurityContext
	securityContext: corev1.#SecurityContext & {
		allowPrivilegeEscalation: *false | bool
		capabilities: drop: *["ALL"] | [...corev1.#Capability]
	}

	securityProfile: {
		enabled:                      *false | bool
		automountServiceAccountToken: *false | bool
		podSecurityContext: corev1.#PodSecurityContext & {
			seccompProfile: type: *"RuntimeDefault" | string
		}
		containerSecurityContext: corev1.#SecurityContext & {
			allowPrivilegeEscalation: *false | bool
			capabilities: drop: *["ALL"] | [...corev1.#Capability]
		}
	}

	if securityProfile.enabled {
		podSecurityContext: {
			for k, v in securityProfile.podSecurityContext if k != "seccompProfile" {
				(k): *v | _
			}
			seccompProfile: type: *securityProfile.podSecurityContext.seccompProfile.type | string
		}
		securityContext: {
			for k, v in securityProfile.containerSecurityContext if k != "allowPrivilegeEscalation" && k != "capabilities" {
				(k): *v | _
			}
		}
	}

	// Scheduling and Pod settings
	nodeSelector: *{} | {[string]: string}
	tolerations: *[] | [...corev1.#Toleration]
	affinity: *{} | corev1.#Affinity
	topologySpreadConstraints: *[] | [...corev1.#TopologySpreadConstraint]
	priorityClassName:             *"" | string
	terminationGracePeriodSeconds: *30 | int & >=0
	podLabels: *{} | {
		[!="app.kubernetes.io/name" & !="app.kubernetes.io/instance" & strings.MaxRunes(253)]: string
	}
	podAnnotations: *{} | timoniv1.#Annotations

	// Extra volumes and manifests
	extraVolumes: *[] | [...corev1.#Volume]
	extraVolumeMounts: *[] | [...corev1.#VolumeMount]
	extraManifests: *[] | [...]

	// Validation constraints
	if !secret.create {
		secret: existingSecret: string & !=""
	}
	if httpRoute.enabled {
		httpRoute: parentRefs: [_, ...]
	}
}

// Instance takes the config values and outputs the Kubernetes objects.
#Instance: {
	config: #Config

	objects: {
		if config.serviceAccount.create {
			sa: #ServiceAccount & {#config: config}
		}
		if config.secret.create && config.secret.existingSecret == "" {
			secret: #Secret & {#config: config}
		}

		svc:    #Service & {#config: config}
		deploy: #Deployment & {#config: config}

		if config.persistence.enabled && config.persistence.existingClaim == "" {
			pvc: #PersistentVolumeClaim & {#config: config}
		}
		if config.httpRoute.enabled {
			httpRoute: #HTTPRoute & {#config: config}
		}
		if len(config.extraManifests) > 0 {
			for i, manifest in config.extraManifests {
				"extra-\(i)": manifest
			}
		}
	}
}
