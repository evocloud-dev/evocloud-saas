package templates

import (
	"list"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#WorkerDeployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name: "\(#config.metadata.name)-\(#config.worker.name)"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": #config.worker.name
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.global.deploymentAnnotations) > 0 || len(#config.worker.deploymentAnnotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.global.deploymentAnnotations[k] == _|_ && #config.worker.deploymentAnnotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.global.deploymentAnnotations if #config.worker.deploymentAnnotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.worker.deploymentAnnotations {
					(k): v
				}
			}
		}
	}
	spec: appsv1.#DeploymentSpec & {
		if #config.worker.deploymentStrategy.type != _|_ {
			strategy: {
				type: #config.worker.deploymentStrategy.type
				if #config.worker.deploymentStrategy.type == "RollingUpdate" && #config.worker.deploymentStrategy.rollingUpdate != _|_ {
					rollingUpdate: #config.worker.deploymentStrategy.rollingUpdate
				}
			}
		}
		if #config.worker.deploymentStrategy.type == _|_ && #config.global.deploymentStrategy.type != _|_ {
			strategy: {
				type: #config.global.deploymentStrategy.type
				if #config.global.deploymentStrategy.type == "RollingUpdate" && #config.global.deploymentStrategy.rollingUpdate != _|_ {
					rollingUpdate: #config.global.deploymentStrategy.rollingUpdate
				}
			}
		}
		if !#config.worker.autoscaling.enabled {
			replicas: #config.worker.replicas
		}
		revisionHistoryLimit: #config.global.revisionHistoryLimit
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": #config.worker.name
		}
		template: {
			metadata: {
				labels: #config.metadata.labels & #config.selector.labels & {
					"app.kubernetes.io/component": #config.worker.name
					"app.kubernetes.io/part-of":   "authentik"
					for k, v in #config.global.additionalLabels {
						(k): v
					}
					for k, v in #config.global.podLabels if #config.worker.podLabels[k] == _|_ {
						(k): v
					}
					for k, v in #config.worker.podLabels {
						(k): v
					}
				}
				if len(#config.global.podAnnotations) > 0 || len(#config.worker.podAnnotations) > 0 {
					annotations: {
						for k, v in #config.global.podAnnotations if #config.worker.podAnnotations[k] == _|_ {
							(k): v
						}
						for k, v in #config.worker.podAnnotations {
							(k): v
						}
					}
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.worker.imagePullSecrets) > 0 {
					imagePullSecrets: #config.worker.imagePullSecrets
				}
				if len(#config.worker.imagePullSecrets) == 0 && len(#config.global.imagePullSecrets) > 0 {
					imagePullSecrets: #config.global.imagePullSecrets
				}
				if #config.worker.serviceAccountName != null && #config.worker.serviceAccountName != "" {
					serviceAccountName: #config.worker.serviceAccountName
				}
				if (#config.worker.serviceAccountName == null || #config.worker.serviceAccountName == "") && #config.serviceAccount.create {
					if #config.serviceAccount.fullnameOverride != "" {
						serviceAccountName: #config.serviceAccount.fullnameOverride
					}
					if #config.serviceAccount.fullnameOverride == "" {
						serviceAccountName: #config.metadata.name
					}
				}
				if #config.worker.automountServiceAccountToken != null {
					automountServiceAccountToken: #config.worker.automountServiceAccountToken
				}
				if len(#config.global.hostAliases) > 0 {
					hostAliases: #config.global.hostAliases
				}
				if len(#config.global.securityContext) > 0 || len(#config.worker.securityContext) > 0 {
					securityContext: {
						for k, v in #config.global.securityContext if #config.worker.securityContext[k] == _|_ {
							(k): v
						}
						for k, v in #config.worker.securityContext {
							(k): v
						}
					}
				}
				if #config.worker.priorityClassName != "" {
					priorityClassName: #config.worker.priorityClassName
				}
				if #config.worker.priorityClassName == "" && #config.global.priorityClassName != "" {
					priorityClassName: #config.global.priorityClassName
				}
				if #config.worker.terminationGracePeriodSeconds > 0 {
					terminationGracePeriodSeconds: #config.worker.terminationGracePeriodSeconds
				}
				if len(#config.worker.initContainers) > 0 {
					initContainers: #config.worker.initContainers
				}
				containers: list.Concat([
					[
						corev1.#Container & {
							name: #config.worker.name
							if #config.worker.image.repository == "" && #config.worker.image.tag == "" && #config.worker.image.digest == "" {
								image: #config.global.image.reference
							}
							if #config.worker.image.repository != "" || #config.worker.image.tag != "" || #config.worker.image.digest != "" {
								let _repo = [if #config.worker.image.repository != "" {#config.worker.image.repository}, #config.global.image.repository][0]
								let _tag = [if #config.worker.image.tag != "" {#config.worker.image.tag}, #config.global.image.tag][0]
								let _digest = [if #config.worker.image.digest != "" {#config.worker.image.digest}, #config.global.image.digest][0]
								if _digest != "" {
									image: "\(_repo):\(_tag)@\(_digest)"
								}
								if _digest == "" {
									image: "\(_repo):\(_tag)"
								}
							}
							if #config.worker.image.pullPolicy != "" {
								imagePullPolicy: #config.worker.image.pullPolicy
							}
							if #config.worker.image.pullPolicy == "" {
								imagePullPolicy: #config.global.image.pullPolicy
							}
							args: ["worker"]
							if len(#config.global.env) > 0 || len(#config.worker.env) > 0 {
								env: list.Concat([#config.global.env, #config.worker.env])
							}
							if #config.authentik.enabled || #config.authentik.existingSecret.secretName != "" || len(#config.global.envFrom) > 0 || len(#config.worker.envFrom) > 0 {
								envFrom: list.Concat([
									if #config.authentik.existingSecret.secretName != "" {
										[{secretRef: name: #config.authentik.existingSecret.secretName}]
									},
									if #config.authentik.existingSecret.secretName == "" && #config.authentik.enabled {
										[{secretRef: name: #config.metadata.name}]
									},
									if #config.authentik.existingSecret.secretName == "" && !#config.authentik.enabled {[]},
									#config.global.envFrom,
									#config.worker.envFrom,
								])
							}
							if #config.geoip.enabled || len(#config.global.volumeMounts) > 0 || len(#config.worker.volumeMounts) > 0 || len(#config.blueprints.configMaps) > 0 || len(#config.blueprints.secrets) > 0 {
								volumeMounts: list.Concat([
									#config.global.volumeMounts,
									#config.worker.volumeMounts,
									if #config.geoip.enabled {[{name: "geoip-db", mountPath: "/geoip"}]},
									if !#config.geoip.enabled {[]},
									[for cmName in #config.blueprints.configMaps {name: "blueprints-cm-\(cmName)", mountPath: "/blueprints/mounted/cm-\(cmName)"}],
									[for secName in #config.blueprints.secrets {name: "blueprints-secret-\(secName)", mountPath: "/blueprints/mounted/secret-\(secName)"}],
								])
							}
							ports: [
								{
									name:          "http"
									containerPort: #config.worker.containerPorts.http
									protocol:      "TCP"
								},
								{
									name:          "metrics"
									containerPort: #config.worker.containerPorts.metrics
									protocol:      "TCP"
								},
							]
							if #config.worker.livenessProbe != null {
								livenessProbe: #config.worker.livenessProbe
							}
							if #config.worker.readinessProbe != null {
								readinessProbe: #config.worker.readinessProbe
							}
							if #config.worker.startupProbe != null {
								startupProbe: #config.worker.startupProbe
							}
							resources: #config.worker.resources
							if len(#config.worker.containerSecurityContext) > 0 {
								securityContext: #config.worker.containerSecurityContext
							}
							if len(#config.worker.lifecycle) > 0 {
								lifecycle: #config.worker.lifecycle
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
					#config.worker.extraContainers,
				])
				if len(#config.worker.affinity) > 0 {
					affinity: #config.worker.affinity
				}
				if len(#config.worker.affinity) == 0 && (#config.global.affinity.podAntiAffinity == "soft" || #config.global.affinity.podAntiAffinity == "hard" || (len(#config.global.affinity.nodeAffinity.matchExpressions) > 0 && (#config.global.affinity.nodeAffinity.type == "soft" || #config.global.affinity.nodeAffinity.type == "hard"))) {
					affinity: {
						if #config.global.affinity.podAntiAffinity == "soft" {
							podAntiAffinity: preferredDuringSchedulingIgnoredDuringExecution: [{
								weight: 100
								podAffinityTerm: {
									labelSelector: matchLabels: #config.selector.labels & {
										"app.kubernetes.io/component": #config.worker.name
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
											"app.kubernetes.io/component": #config.worker.name
										}
										topologyKey: "topology.kubernetes.io/zone"
									}
								}]
								requiredDuringSchedulingIgnoredDuringExecution: [{
									labelSelector: matchLabels: #config.selector.labels & {
										"app.kubernetes.io/component": #config.worker.name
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
				if len(#config.worker.nodeSelector) > 0 {
					nodeSelector: #config.worker.nodeSelector
				}
				if len(#config.worker.nodeSelector) == 0 && len(#config.global.nodeSelector) > 0 {
					nodeSelector: #config.global.nodeSelector
				}
				if len(#config.worker.tolerations) > 0 {
					tolerations: #config.worker.tolerations
				}
				if len(#config.worker.tolerations) == 0 && len(#config.global.tolerations) > 0 {
					tolerations: #config.global.tolerations
				}
				if len(#config.worker.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: [
						for c in #config.worker.topologySpreadConstraints {
							c
							if c.labelSelector == _|_ {
								labelSelector: matchLabels: #config.selector.labels & {
									"app.kubernetes.io/component": #config.worker.name
								}
							}
						},
					]
				}
				if len(#config.worker.topologySpreadConstraints) == 0 && len(#config.global.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: [
						for c in #config.global.topologySpreadConstraints {
							c
							if c.labelSelector == _|_ {
								labelSelector: matchLabels: #config.selector.labels & {
									"app.kubernetes.io/component": #config.worker.name
								}
							}
						},
					]
				}
				if #config.geoip.enabled || len(#config.global.volumes) > 0 || len(#config.worker.volumes) > 0 || len(#config.blueprints.configMaps) > 0 || len(#config.blueprints.secrets) > 0 {
					volumes: list.Concat([
						#config.global.volumes,
						#config.worker.volumes,
						if #config.geoip.enabled {[{name: "geoip-db", emptyDir: {}}]},
						if !#config.geoip.enabled {[]},
						[for cmName in #config.blueprints.configMaps {name: "blueprints-cm-\(cmName)", configMap: name: cmName}],
						[for secName in #config.blueprints.secrets {name: "blueprints-secret-\(secName)", secret: secretName: secName}],
					])
				}
				enableServiceLinks: true
				if #config.worker.hostNetwork {
					hostNetwork: #config.worker.hostNetwork
				}
				if len(#config.worker.dnsConfig) > 0 {
					dnsConfig: #config.worker.dnsConfig
				}
				if #config.worker.dnsPolicy != "" {
					dnsPolicy: #config.worker.dnsPolicy
				}
			}
		}
	}
}
