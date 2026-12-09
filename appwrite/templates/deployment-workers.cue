package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#DeploymentWorker: appsv1.#Deployment & {
	#config:     #Config
	#workerName: string
	#entrypoint: string
	#workerCfg:  #WorkerConfig

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config._fullname)-worker-\(#workerName)"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "worker-\(#workerName)"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #workerCfg.replicaCount
		selector: matchLabels: #config._selectorLabels & {
			"app.kubernetes.io/component": "worker-\(#workerName)"
		}
		template: {
			metadata: {
				labels: #config._selectorLabels & {
					"app.kubernetes.io/component": "worker-\(#workerName)"
				}
			}
			spec: corev1.#PodSpec & {
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				serviceAccountName:            #config._serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				initContainers:                #config._initContainersWithSchema
				containers: [
					{
						name:            "worker"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: [#entrypoint]
						env:             #config._commonEnv
						volumeMounts:    #config._sharedVolumeMounts
						securityContext: #config.securityContext
						if len(#workerCfg.resources) > 0 {
							resources: #workerCfg.resources
						}
						if len(#workerCfg.resources) == 0 && len(#config.workers.resources) > 0 {
							resources: #config.workers.resources
						}
					},
				]
				volumes: #config._sharedVolumes
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if #config.affinity != _|_ {
					affinity: #config.affinity
				}
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
			}
		}
	}
}
