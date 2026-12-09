package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#DeploymentScheduler: appsv1.#Deployment & {
	#config:        #Config
	#schedulerName: string
	#entrypoint:    string
	#schedulerCfg:  #SchedulerConfig

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config._fullname)-scheduler-\(#schedulerName)"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "scheduler-\(#schedulerName)"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		selector: matchLabels: #config._selectorLabels & {
			"app.kubernetes.io/component": "scheduler-\(#schedulerName)"
		}
		template: {
			metadata: {
				labels: #config._selectorLabels & {
					"app.kubernetes.io/component": "scheduler-\(#schedulerName)"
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
						name:            "scheduler"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: [#entrypoint]
						env:             #config._commonEnv
						volumeMounts:    #config._sharedVolumeMounts
						securityContext: #config.securityContext
						if len(#schedulerCfg.resources) > 0 {
							resources: #schedulerCfg.resources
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

#DeploymentMaintenance: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config._fullname)-maintenance"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "maintenance"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		selector: matchLabels: #config._selectorLabels & {
			"app.kubernetes.io/component": "maintenance"
		}
		template: {
			metadata: {
				labels: #config._selectorLabels & {
					"app.kubernetes.io/component": "maintenance"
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
						name:            "maintenance"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["maintenance"]
						env:             #config._commonEnv
						volumeMounts:    #config._sharedVolumeMounts
						securityContext: #config.securityContext
						if len(#config.maintenance.resources) > 0 {
							resources: #config.maintenance.resources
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

#DeploymentTaskStatsResources: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      "\(#config._fullname)-task-stats-resources"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "task-stats-resources"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: 1
		selector: matchLabels: #config._selectorLabels & {
			"app.kubernetes.io/component": "task-stats-resources"
		}
		template: {
			metadata: {
				labels: #config._selectorLabels & {
					"app.kubernetes.io/component": "task-stats-resources"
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
						name:            "task"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["stats-resources"]
						env:             #config._commonEnv
						volumeMounts:    #config._sharedVolumeMounts
						securityContext: #config.securityContext
						if len(#config.tasks.statsResources.resources) > 0 {
							resources: #config.tasks.statsResources.resources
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
