package templates

import (
	"list"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ServerDeployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name: "\(#config.metadata.name)-\(#config.server.name)"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": #config.server.name
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.global.deploymentAnnotations) > 0 || len(#config.server.deploymentAnnotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.global.deploymentAnnotations[k] == _|_ && #config.server.deploymentAnnotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.global.deploymentAnnotations if #config.server.deploymentAnnotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.server.deploymentAnnotations {
					(k): v
				}
			}
		}
	}
	spec: appsv1.#DeploymentSpec & {
		if #config.server.deploymentStrategy.type != _|_ {
			strategy: {
				type: #config.server.deploymentStrategy.type
				if #config.server.deploymentStrategy.type == "RollingUpdate" && #config.server.deploymentStrategy.rollingUpdate != _|_ {
					rollingUpdate: #config.server.deploymentStrategy.rollingUpdate
				}
			}
		}
		if #config.server.deploymentStrategy.type == _|_ && #config.global.deploymentStrategy.type != _|_ {
			strategy: {
				type: #config.global.deploymentStrategy.type
				if #config.global.deploymentStrategy.type == "RollingUpdate" && #config.global.deploymentStrategy.rollingUpdate != _|_ {
					rollingUpdate: #config.global.deploymentStrategy.rollingUpdate
				}
			}
		}
		if !#config.server.autoscaling.enabled {
			replicas: #config.server.replicas
		}
		revisionHistoryLimit: #config.global.revisionHistoryLimit
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": #config.server.name
		}
		template: {
			metadata: {
				labels: #config.metadata.labels & #config.selector.labels & {
					"app.kubernetes.io/component": #config.server.name
					"app.kubernetes.io/part-of":   "authentik"
					for k, v in #config.global.additionalLabels {
						(k): v
					}
					for k, v in #config.global.podLabels if #config.server.podLabels[k] == _|_ {
						(k): v
					}
					for k, v in #config.server.podLabels {
						(k): v
					}
				}
				if len(#config.global.podAnnotations) > 0 || len(#config.server.podAnnotations) > 0 {
					annotations: {
						for k, v in #config.global.podAnnotations if #config.server.podAnnotations[k] == _|_ {
							(k): v
						}
						for k, v in #config.server.podAnnotations {
							(k): v
						}
					}
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.server.imagePullSecrets) > 0 {
					imagePullSecrets: #config.server.imagePullSecrets
				}
				if len(#config.server.imagePullSecrets) == 0 && len(#config.global.imagePullSecrets) > 0 {
					imagePullSecrets: #config.global.imagePullSecrets
				}
				if #config.server.serviceAccountName != null && #config.server.serviceAccountName != "" {
					serviceAccountName: #config.server.serviceAccountName
				}
				if (#config.server.serviceAccountName == null || #config.server.serviceAccountName == "") && #config.serviceAccount.create {
					if #config.serviceAccount.fullnameOverride != "" {
						serviceAccountName: #config.serviceAccount.fullnameOverride
					}
					if #config.serviceAccount.fullnameOverride == "" {
						serviceAccountName: #config.metadata.name
					}
				}
				if #config.server.automountServiceAccountToken != null {
					automountServiceAccountToken: #config.server.automountServiceAccountToken
				}
				if len(#config.global.hostAliases) > 0 {
					hostAliases: #config.global.hostAliases
				}
				if len(#config.global.securityContext) > 0 || len(#config.server.securityContext) > 0 {
					securityContext: {
						for k, v in #config.global.securityContext if #config.server.securityContext[k] == _|_ {
							(k): v
						}
						for k, v in #config.server.securityContext {
							(k): v
						}
					}
				}
				if #config.server.priorityClassName != "" {
					priorityClassName: #config.server.priorityClassName
				}
				if #config.server.priorityClassName == "" && #config.global.priorityClassName != "" {
					priorityClassName: #config.global.priorityClassName
				}
				if #config.server.terminationGracePeriodSeconds > 0 {
					terminationGracePeriodSeconds: #config.server.terminationGracePeriodSeconds
				}
				if len(#config.server.initContainers) > 0 {
					initContainers: #config.server.initContainers
				}
				containers: list.Concat([
					[
						corev1.#Container & {
							name: #config.server.name
							if #config.server.image.repository == "" && #config.server.image.tag == "" && #config.server.image.digest == "" {
								image: #config.global.image.reference
							}
							if #config.server.image.repository != "" || #config.server.image.tag != "" || #config.server.image.digest != "" {
								let _repo = [if #config.server.image.repository != "" {#config.server.image.repository}, #config.global.image.repository][0]
								let _tag = [if #config.server.image.tag != "" {#config.server.image.tag}, #config.global.image.tag][0]
								let _digest = [if #config.server.image.digest != "" {#config.server.image.digest}, #config.global.image.digest][0]
								if _digest != "" {
									image: "\(_repo):\(_tag)@\(_digest)"
								}
								if _digest == "" {
									image: "\(_repo):\(_tag)"
								}
							}
							if #config.server.image.pullPolicy != "" {
								imagePullPolicy: #config.server.image.pullPolicy
							}
							if #config.server.image.pullPolicy == "" {
								imagePullPolicy: #config.global.image.pullPolicy
							}
							args: ["server"]
							if len(#config.global.env) > 0 || len(#config.server.env) > 0 {
								env: list.Concat([#config.global.env, #config.server.env])
							}
							if #config.authentik.enabled || #config.authentik.existingSecret.secretName != "" || len(#config.global.envFrom) > 0 || len(#config.server.envFrom) > 0 {
								envFrom: list.Concat([
									if #config.authentik.existingSecret.secretName != "" {
										[{secretRef: name: #config.authentik.existingSecret.secretName}]
									},
									if #config.authentik.existingSecret.secretName == "" && #config.authentik.enabled {
										[{secretRef: name: #config.metadata.name}]
									},
									if #config.authentik.existingSecret.secretName == "" && !#config.authentik.enabled {[]},
									#config.global.envFrom,
									#config.server.envFrom,
								])
							}
							if #config.geoip.enabled || len(#config.global.volumeMounts) > 0 || len(#config.server.volumeMounts) > 0 {
								volumeMounts: list.Concat([
									#config.global.volumeMounts,
									#config.server.volumeMounts,
									if #config.geoip.enabled {[{name: "geoip-db", mountPath: "/geoip"}]},
									if !#config.geoip.enabled {[]},
								])
							}
							ports: [
								{
									name:          "http"
									containerPort: #config.server.containerPorts.http
									protocol:      "TCP"
								},
								{
									name:          "https"
									containerPort: #config.server.containerPorts.https
									protocol:      "TCP"
								},
								{
									name:          "metrics"
									containerPort: #config.server.containerPorts.metrics
									protocol:      "TCP"
								},
							]
							if #config.server.livenessProbe != null {
								livenessProbe: #config.server.livenessProbe
							}
							if #config.server.readinessProbe != null {
								readinessProbe: #config.server.readinessProbe
							}
							if #config.server.startupProbe != null {
								startupProbe: #config.server.startupProbe
							}
							resources: #config.server.resources
							if len(#config.server.containerSecurityContext) > 0 {
								securityContext: #config.server.containerSecurityContext
							}
							if len(#config.server.lifecycle) > 0 {
								lifecycle: #config.server.lifecycle
							}
						},
					],
					if #config.geoip.enabled {
						[
							corev1.#Container & {
								name:            "geoip"
								image:           #config.geoip.image.reference
								imagePullPolicy: #config.geoip.image.pullPolicy
								env: list.Concat([
									#config.geoip.env,
									[
										{name: "GEOIPUPDATE_FREQUENCY", value: "\(#config.geoip.updateInterval)"},
										{name: "GEOIPUPDATE_PRESERVE_FILE_TIMES", value: "1"},
										if #config.geoip.existingSecret.secretName == "" {
											name: "GEOIPUPDATE_ACCOUNT_ID"
											valueFrom: secretKeyRef: {name: #config.metadata.name, key: "GEOIPUPDATE_ACCOUNT_ID"}
										},
										if #config.geoip.existingSecret.secretName == "" {
											name: "GEOIPUPDATE_LICENSE_KEY"
											valueFrom: secretKeyRef: {name: #config.metadata.name, key: "GEOIPUPDATE_LICENSE_KEY"}
										},
										if #config.geoip.existingSecret.secretName != "" {
											name: "GEOIPUPDATE_ACCOUNT_ID"
											valueFrom: secretKeyRef: {name: #config.geoip.existingSecret.secretName, key: #config.geoip.existingSecret.accountId}
										},
										if #config.geoip.existingSecret.secretName != "" {
											name: "GEOIPUPDATE_LICENSE_KEY"
											valueFrom: secretKeyRef: {name: #config.geoip.existingSecret.secretName, key: #config.geoip.existingSecret.licenseKey}
										},
										{name: "GEOIPUPDATE_EDITION_IDS", value: #config.geoip.editionIds},
									],
								])
								if len(#config.geoip.envFrom) > 0 {
									envFrom: #config.geoip.envFrom
								}
								volumeMounts: list.Concat([
									#config.geoip.volumeMounts,
									[{name: "geoip-db", mountPath: "/usr/share/GeoIP"}],
								])
								resources: #config.geoip.resources
								if len(#config.geoip.containerSecurityContext) > 0 {
									securityContext: #config.geoip.containerSecurityContext
								}
							},
						]
					},
					if !#config.geoip.enabled {[]},
					#config.server.extraContainers,
				])
				if len(#config.server.affinity) > 0 {
					affinity: #config.server.affinity
				}
				if len(#config.server.affinity) == 0 && (#config.global.affinity.podAntiAffinity == "soft" || #config.global.affinity.podAntiAffinity == "hard" || (len(#config.global.affinity.nodeAffinity.matchExpressions) > 0 && (#config.global.affinity.nodeAffinity.type == "soft" || #config.global.affinity.nodeAffinity.type == "hard"))) {
					affinity: {
						if #config.global.affinity.podAntiAffinity == "soft" {
							podAntiAffinity: preferredDuringSchedulingIgnoredDuringExecution: [{
								weight: 100
								podAffinityTerm: {
									labelSelector: matchLabels: #config.selector.labels & {
										"app.kubernetes.io/component": #config.server.name
									}
									topologyKey: "kubernetes.io/hostname"
								}
							}]
						}
						if #config.global.affinity.podAntiAffinity == "hard" {
							podAntiAffinity: {
								preferredDuringSchedulingIgnoredDuringExecution: [{
									weight: 100
									podAffinityTerm: {
										labelSelector: matchLabels: #config.selector.labels & {
											"app.kubernetes.io/component": #config.server.name
										}
										topologyKey: "topology.kubernetes.io/zone"
									}
								}]
								requiredDuringSchedulingIgnoredDuringExecution: [{
									labelSelector: matchLabels: #config.selector.labels & {
										"app.kubernetes.io/component": #config.server.name
									}
									topologyKey: "kubernetes.io/hostname"
								}]
							}
						}
						if len(#config.global.affinity.nodeAffinity.matchExpressions) > 0 && #config.global.affinity.nodeAffinity.type == "soft" {
							nodeAffinity: preferredDuringSchedulingIgnoredDuringExecution: [{
								weight: 1
								preference: matchExpressions: #config.global.affinity.nodeAffinity.matchExpressions
							}]
						}
						if len(#config.global.affinity.nodeAffinity.matchExpressions) > 0 && #config.global.affinity.nodeAffinity.type == "hard" {
							nodeAffinity: requiredDuringSchedulingIgnoredDuringExecution: nodeSelectorTerms: [{
								matchExpressions: #config.global.affinity.nodeAffinity.matchExpressions
							}]
						}
					}
				}
				if len(#config.server.nodeSelector) > 0 {
					nodeSelector: #config.server.nodeSelector
				}
				if len(#config.server.nodeSelector) == 0 && len(#config.global.nodeSelector) > 0 {
					nodeSelector: #config.global.nodeSelector
				}
				if len(#config.server.tolerations) > 0 {
					tolerations: #config.server.tolerations
				}
				if len(#config.server.tolerations) == 0 && len(#config.global.tolerations) > 0 {
					tolerations: #config.global.tolerations
				}
				if len(#config.server.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: [
						for c in #config.server.topologySpreadConstraints {
							c
							if c.labelSelector == _|_ {
								labelSelector: matchLabels: #config.selector.labels & {
									"app.kubernetes.io/component": #config.server.name
								}
							}
						},
					]
				}
				if len(#config.server.topologySpreadConstraints) == 0 && len(#config.global.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: [
						for c in #config.global.topologySpreadConstraints {
							c
							if c.labelSelector == _|_ {
								labelSelector: matchLabels: #config.selector.labels & {
									"app.kubernetes.io/component": #config.server.name
								}
							}
						},
					]
				}
				if #config.geoip.enabled || len(#config.global.volumes) > 0 || len(#config.server.volumes) > 0 {
					volumes: list.Concat([
						#config.global.volumes,
						#config.server.volumes,
						if #config.geoip.enabled {[{name: "geoip-db", emptyDir: {}}]},
						if !#config.geoip.enabled {[]},
					])
				}
				enableServiceLinks: true
				if #config.server.hostNetwork {
					hostNetwork: #config.server.hostNetwork
				}
				if len(#config.server.dnsConfig) > 0 {
					dnsConfig: #config.server.dnsConfig
				}
				if #config.server.dnsPolicy != "" {
					dnsPolicy: #config.server.dnsPolicy
				}
			}
		}
	}
}
