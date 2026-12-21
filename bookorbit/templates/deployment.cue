package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#BookOrbitAppDeployment: appsv1.#Deployment & {
	#config: #Config
	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config.metadata.name)-app"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "core"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.app.replicaCount
		strategy: type: appsv1.#RecreateDeploymentStrategyType
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": "core"
		}
		template: {
			metadata: {
				labels: #config.selector.labels & {
					"app.kubernetes.io/component": "core"
				}
				annotations: {
					"seccomp.security.alpha.kubernetes.io/pod":           "runtime/default"
					"container.seccomp.security.alpha.kubernetes.io/pod": "runtime/default"
				}
			}
			spec: corev1.#PodSpec & {
				terminationGracePeriodSeconds: 30
				automountServiceAccountToken:  false
				serviceAccountName:            #config.metadata.name
				securityContext: {
					fsGroupChangePolicy: "OnRootMismatch"
					seccompProfile: type: "RuntimeDefault"
				}
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if #config.affinity != _|_ {
					affinity: #config.affinity
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				initContainers: [
					{
						name:            "wait-for-postgres"
						image:           "\(#config.postgresql.primary.image.repository):\(#config.postgresql.primary.image.tag)"
						imagePullPolicy: #config.postgresql.primary.image.pullPolicy
						command: [
							"sh",
							"-c",
							"if [ -z \"$POSTGRES_HOST\" ]; then exit 0; fi; until pg_isready -h \"$POSTGRES_HOST\" -p \"$POSTGRES_PORT\" -U \"$POSTGRES_USER\" -d \"$POSTGRES_DB\"; do echo 'waiting for postgres...'; sleep 2; done",
						]
						envFrom: [
							{
								configMapRef: name: "\(#config.metadata.name)-app-config"
							},
						]
						resources: {
							requests: {
								cpu:    "50m"
								memory: "32Mi"
							}
							limits: {
								cpu:    "100m"
								memory: "64Mi"
							}
						}
						securityContext: {
							runAsNonRoot:             true
							runAsUser:                999
							runAsGroup:               999
							readOnlyRootFilesystem:   true
							allowPrivilegeEscalation: false
							privileged:               false
							capabilities: drop: ["ALL"]
						}
					},
				]
				containers: [
					{
						name:            "bookorbit"
						image:           "\(#config.app.image.repository):\(#config.app.image.tag)"
						imagePullPolicy: #config.app.image.pullPolicy
						ports: [
							{
								name:          "http"
								containerPort: #config.app.service.targetPort
								protocol:      "TCP"
							},
						]
						envFrom: [
							{
								configMapRef: name: "\(#config.metadata.name)-app-config"
							},
							{
								secretRef: {
									if #config.secrets.existingSecret != "" {
										name: #config.secrets.existingSecret
									}
									if #config.secrets.existingSecret == "" {
										name: "\(#config.metadata.name)-app-secrets"
									}
								}
							},
						]
						if #config.database.external.existingSecret != "" || len(#config.extraEnv) > 0 {
							env: [
								if #config.database.external.existingSecret != "" {
									{
										name: "POSTGRES_PASSWORD"
										valueFrom: secretKeyRef: {
											name: #config.database.external.existingSecret
											key:  #config.database.external.existingSecretPasswordKey
										}
									}
								},
								for e in #config.extraEnv {e},
							]
						}
						if #config.app.healthCheck.enabled {
							startupProbe: {
								httpGet: {
									path: #config.app.healthCheck.path
									port: "http"
								}
								initialDelaySeconds: 5
								periodSeconds:       5
								timeoutSeconds:      #config.app.healthCheck.timeoutSeconds
								failureThreshold:    24
							}
							livenessProbe: {
								httpGet: {
									path: #config.app.healthCheck.path
									port: "http"
								}
								initialDelaySeconds: #config.app.healthCheck.initialDelaySeconds
								periodSeconds:       #config.app.healthCheck.periodSeconds
								timeoutSeconds:      #config.app.healthCheck.timeoutSeconds
								failureThreshold:    #config.app.healthCheck.failureThreshold
							}
							readinessProbe: {
								httpGet: {
									path: #config.app.healthCheck.path
									port: "http"
								}
								initialDelaySeconds: 5
								periodSeconds:       10
								timeoutSeconds:      #config.app.healthCheck.timeoutSeconds
								failureThreshold:    #config.app.healthCheck.failureThreshold
							}
						}
						volumeMounts: [
							{
								name:      "books"
								mountPath: "/books"
							},
							{
								name:      "data"
								mountPath: "/data"
							},
							{
								name:      "tmp"
								mountPath: "/tmp"
							},
							for vm in #config.extraVolumeMounts {vm},
						]
						resources: #config.app.resources
						if #config.securityContext.enabled {
							securityContext: {
								readOnlyRootFilesystem:   #config.securityContext.readOnlyRootFilesystem
								allowPrivilegeEscalation: #config.securityContext.allowPrivilegeEscalation
								capabilities:             #config.securityContext.capabilities
							}
						}
					},
				]
				volumes: [
					{
						name: "books"
						persistentVolumeClaim: {
							if #config.storage.books.existingClaim != "" {
								claimName: #config.storage.books.existingClaim
							}
							if #config.storage.books.existingClaim == "" {
								claimName: "\(#config.metadata.name)-books-pvc"
							}
						}
					},
					{
						name: "data"
						persistentVolumeClaim: {
							if #config.storage.data.existingClaim != "" {
								claimName: #config.storage.data.existingClaim
							}
							if #config.storage.data.existingClaim == "" {
								claimName: "\(#config.metadata.name)-data-pvc"
							}
						}
					},
					{
						name: "tmp"
						emptyDir: {}
					},
					for v in #config.extraVolumes {v},
				]
			}
		}
	}
}
