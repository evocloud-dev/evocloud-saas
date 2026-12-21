package templates

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config:    #Config
	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		strategy: type:        appsv1.#RecreateDeploymentStrategyType
		selector: matchLabels: #config.selector.labels
		template: {
			metadata: {
				labels: {
					for k, v in #config.selector.labels {(k): v}
					for k, v in #config.podLabels {(k): v}
				}
				annotations: {
					"checksum/config": hex.Encode(sha256.Sum256(json.Marshal(#config.xyops)))
					for k, v in #config.podAnnotations if k != "checksum/config" {(k): v}
				}
			}
			spec: corev1.#PodSpec & {
				if #config.xyops.hostname != "" {
					hostname: #config.xyops.hostname
				}
				if #config.xyops.hostname == "" {
					hostname: #config.metadata.name
				}
				if #config.serviceAccount.name != "" {
					serviceAccountName: #config.serviceAccount.name
				}
				if #config.serviceAccount.name == "" {
					if #config.serviceAccount.create {
						serviceAccountName: #config.metadata.name
					}
					if !#config.serviceAccount.create {
						serviceAccountName: "default"
					}
				}
				if #config.securityProfile.enabled {
					automountServiceAccountToken: #config.securityProfile.automountServiceAccountToken
				}
				if !#config.securityProfile.enabled {
					automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				}
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
				if len(#config.podSecurityContext) > 0 {
					securityContext: #config.podSecurityContext
				}
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				containers: [
					{
						name:            "xyops"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						ports: [
							{
								name:          "http"
								containerPort: #config.xyops.port
								protocol:      corev1.#ProtocolTCP
							},
							if #config.xyops.httpsEnabled {
								name:          "https"
								containerPort: #config.xyops.httpsPort
								protocol:      corev1.#ProtocolTCP
							},
						]
						env: [
							{
								name: "XYOPS_secret_key"
								valueFrom: secretKeyRef: {
									if #config.secret.existingSecret != "" {
										name: #config.secret.existingSecret
									}
									if #config.secret.existingSecret == "" {
										name: #config.metadata.name
									}
									key: "secret_key"
								}
							},
							{
								name: "XYOPS_masters"
								if #config.xyops.masters != "" {
									value: #config.xyops.masters
								}
								if #config.xyops.masters == "" && #config.xyops.hostname != "" {
									value: #config.xyops.hostname
								}
								if #config.xyops.masters == "" && #config.xyops.hostname == "" {
									value: #config.metadata.name
								}
							},
							{
								name:  "XYOPS_base_app_url"
								value: #config.xyops.baseUrl
							},
							{
								name:  "XYOPS_xysat_local"
								value: "\(#config.xyops.xysatLocal)"
							},
							{
								name:  "XYOPS_WebServer__port"
								value: "\(#config.xyops.port)"
							},
							{
								name:  "XYOPS_WebServer__https"
								value: "\(#config.xyops.httpsEnabled)"
							},
							if #config.xyops.httpsEnabled {
								name:  "XYOPS_WebServer__https_port"
								value: "\(#config.xyops.httpsPort)"
							},
							{
								name:  "XYOPS_email_from"
								value: #config.xyops.emailFrom
							},
							{
								name:  "XYOPS_mail_settings__host"
								value: #config.xyops.smtpHost
							},
							{
								name:  "XYOPS_mail_settings__port"
								value: "\(#config.xyops.smtpPort)"
							},
							{
								name:  "TZ"
								value: #config.xyops.timezone
							},
							{
								name:  "NODE_MAX_MEMORY"
								value: "\(#config.xyops.nodeMaxMemory)"
							},
							for envVar in #config.xyops.extraEnv {
								envVar
							},
						]
						if #config.probes.startup.enabled {
							startupProbe: {
								httpGet: {
									path: "/api/app/config"
									port: "http"
								}
								initialDelaySeconds: #config.probes.startup.initialDelaySeconds
								periodSeconds:       #config.probes.startup.periodSeconds
								timeoutSeconds:      #config.probes.startup.timeoutSeconds
								failureThreshold:    #config.probes.startup.failureThreshold
							}
						}
						if #config.probes.liveness.enabled {
							livenessProbe: {
								httpGet: {
									path: "/api/app/config"
									port: "http"
								}
								initialDelaySeconds: #config.probes.liveness.initialDelaySeconds
								periodSeconds:       #config.probes.liveness.periodSeconds
								timeoutSeconds:      #config.probes.liveness.timeoutSeconds
								failureThreshold:    #config.probes.liveness.failureThreshold
							}
						}
						if #config.probes.readiness.enabled {
							readinessProbe: {
								httpGet: {
									path: "/api/app/config"
									port: "http"
								}
								initialDelaySeconds: #config.probes.readiness.initialDelaySeconds
								periodSeconds:       #config.probes.readiness.periodSeconds
								timeoutSeconds:      #config.probes.readiness.timeoutSeconds
								failureThreshold:    #config.probes.readiness.failureThreshold
							}
						}
						resources:       #config.resources
						securityContext: #config.securityContext
						volumeMounts: [
							{
								name:      "data"
								mountPath: "/opt/xyops/data"
							},
							{
								name:      "conf"
								mountPath: "/opt/xyops/conf"
							},
							{
								name:      "logs"
								mountPath: "/opt/xyops/logs"
							},
							{
								name:      "temp"
								mountPath: "/opt/xyops/temp"
							},
							for vm in #config.extraVolumeMounts {
								vm
							},
						]
					},
				]
				volumes: [
					{
						name: "data"
						if #config.persistence.enabled {
							if #config.persistence.existingClaim != "" {
								persistentVolumeClaim: claimName: #config.persistence.existingClaim
							}
							if #config.persistence.existingClaim == "" {
								persistentVolumeClaim: claimName: "\(#config.metadata.name)-data"
							}
						}
						if !#config.persistence.enabled {
							emptyDir: {}
						}
					},
					{
						name: "conf"
						emptyDir: {}
					},
					{
						name: "logs"
						emptyDir: {}
					},
					{
						name: "temp"
						emptyDir: {}
					},
					for v in #config.extraVolumes {
						v
					},
				]
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.affinity) > 0 {
					affinity: #config.affinity
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if len(#config.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
			}
		}
	}
}
