package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#ReadAloudWorker: {
	#config: #Config

	_healthProbeCmd: [
		"node",
		"-e",
		"fetch('http://127.0.0.1:8787/health',{headers:{authorization:'Bearer '+process.env.READ_ALOUD_WORKER_TOKEN}}).then(r=>{if(!r.ok)process.exit(1)})",
	]

	service: corev1.#Service & {
		apiVersion: "v1"
		kind:       "Service"
		metadata: {
			name:      "\(#config.metadata.name)-read-aloud-worker"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "read-aloud-worker"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: corev1.#ServiceSpec & {
			type: #config.readAloudWorker.service.type
			selector: #config.selector.labels & {
				"app.kubernetes.io/component": "read-aloud-worker"
			}
			ports: [
				{
					name:       "http"
					port:       #config.readAloudWorker.service.port
					targetPort: "http"
					protocol:   "TCP"
				},
			]
		}
	}

	deployment: appsv1.#Deployment & {
		apiVersion: "apps/v1"
		kind:       "Deployment"
		metadata: {
			name:      "\(#config.metadata.name)-read-aloud-worker"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "read-aloud-worker"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: appsv1.#DeploymentSpec & {
			replicas: #config.readAloudWorker.replicaCount
			strategy: type: appsv1.#RecreateDeploymentStrategyType
			selector: matchLabels: #config.selector.labels & {
				"app.kubernetes.io/component": "read-aloud-worker"
			}
			template: {
				metadata: {
					labels: #config.selector.labels & {
						"app.kubernetes.io/component": "read-aloud-worker"
					}
					annotations: {
						"seccomp.security.alpha.kubernetes.io/pod":           "runtime/default"
						"container.seccomp.security.alpha.kubernetes.io/pod": "runtime/default"
					}
				}
				spec: corev1.#PodSpec & {
					terminationGracePeriodSeconds: 60
					automountServiceAccountToken:  false
					serviceAccountName:            #config.metadata.name
					securityContext: {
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
							name:            "wait-for-app"
							image:           "\(#config.readAloudWorker.image.repository):\(#config.readAloudWorker.image.tag)"
							imagePullPolicy: #config.readAloudWorker.image.pullPolicy
							command: [
								"node",
								"-e",
								"const url='http://\(#config.metadata.name)-app.\(#config.metadata.namespace).svc.cluster.local:\(#config.app.service.port)\(#config.app.healthCheck.path)';(async()=>{for(;;){try{const r=await fetch(url);if(r.ok)process.exit(0)}catch{}await new Promise(r=>setTimeout(r,2000))}})()",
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
								runAsUser:                #config.config.PUID
								runAsGroup:               #config.config.PGID
								readOnlyRootFilesystem:   true
								allowPrivilegeEscalation: false
								privileged:               false
								capabilities: drop: ["ALL"]
							}
						},
					]
					containers: [
						{
							name:            "read-aloud-worker"
							image:           "\(#config.readAloudWorker.image.repository):\(#config.readAloudWorker.image.tag)"
							imagePullPolicy: #config.readAloudWorker.image.pullPolicy
							ports: [
								{
									name:          "http"
									containerPort: 8787
									protocol:      "TCP"
								},
							]
							env: [
								{
									name: "READ_ALOUD_WORKER_TOKEN"
									valueFrom: secretKeyRef: {
										if #config.secrets.existingSecret != "" {
											name: #config.secrets.existingSecret
										}
										if #config.secrets.existingSecret == "" {
											name: "\(#config.metadata.name)-app-secrets"
										}
										key: "READ_ALOUD_WORKER_TOKEN"
									}
								},
								{
									name:  "READ_ALOUD_LIBRARY_ROOTS"
									value: #config.readAloudWorker.config.libraryRoots
								},
								{
									name:  "READ_ALOUD_WORK_ROOT"
									value: "/data/read-aloud/jobs"
								},
								{
									name:  "READ_ALOUD_CTC_DEVICE"
									value: #config.readAloudWorker.config.ctcDevice
								},
								{
									name:  "READ_ALOUD_CTC_DTYPE"
									value: #config.readAloudWorker.config.ctcDtype
								},
								if #config.readAloudWorker.config.ctcBatchSize != "" {
									{
										name:  "READ_ALOUD_CTC_BATCH_SIZE"
										value: #config.readAloudWorker.config.ctcBatchSize
									}
								},
								if #config.readAloudWorker.config.ctcServerUrl != "" {
									{
										name:  "READ_ALOUD_CTC_SERVER_URL"
										value: #config.readAloudWorker.config.ctcServerUrl
									}
								},
								{
									name: "READ_ALOUD_CTC_SERVER_API_KEY"
									valueFrom: secretKeyRef: {
										if #config.secrets.existingSecret != "" {
											name: #config.secrets.existingSecret
										}
										if #config.secrets.existingSecret == "" {
											name: "\(#config.metadata.name)-app-secrets"
										}
										key:      "READ_ALOUD_CTC_SERVER_API_KEY"
										optional: true
									}
								},
							]
							if #config.readAloudWorker.healthCheck.enabled {
								startupProbe: {
									exec: command: _healthProbeCmd
									initialDelaySeconds: 10
									periodSeconds:       10
									timeoutSeconds:      #config.readAloudWorker.healthCheck.timeoutSeconds
									failureThreshold:    18
								}
								readinessProbe: {
									exec: command: _healthProbeCmd
									initialDelaySeconds: #config.readAloudWorker.healthCheck.initialDelaySeconds
									periodSeconds:       #config.readAloudWorker.healthCheck.periodSeconds
									timeoutSeconds:      #config.readAloudWorker.healthCheck.timeoutSeconds
									failureThreshold:    #config.readAloudWorker.healthCheck.failureThreshold
								}
								livenessProbe: {
									exec: command: _healthProbeCmd
									initialDelaySeconds: #config.readAloudWorker.healthCheck.initialDelaySeconds
									periodSeconds:       #config.readAloudWorker.healthCheck.periodSeconds
									timeoutSeconds:      #config.readAloudWorker.healthCheck.timeoutSeconds
									failureThreshold:    #config.readAloudWorker.healthCheck.failureThreshold
								}
							}
							volumeMounts: [
								{
									name:      "books"
									mountPath: "/books"
									readOnly:  true
								},
								{
									name:      "data"
									mountPath: "/data/read-aloud"
									subPath:   "read-aloud"
								},
								for vm in #config.extraVolumeMounts {vm},
							]
							resources: #config.readAloudWorker.resources
							securityContext: {
								runAsNonRoot:             true
								runAsUser:                #config.config.PUID
								runAsGroup:               #config.config.PGID
								readOnlyRootFilesystem:   true
								allowPrivilegeEscalation: false
								privileged:               false
								capabilities: drop: ["ALL"]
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
						for v in #config.extraVolumes {v},
					]
				}
			}
		}
	}
}
