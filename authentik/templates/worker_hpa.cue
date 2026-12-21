package templates

import (
	autoscalingv2 "k8s.io/api/autoscaling/v2"
)

#WorkerHPA: autoscalingv2.#HorizontalPodAutoscaler & {
	#config: #Config

	apiVersion: "autoscaling/v2"
	kind:       "HorizontalPodAutoscaler"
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
		if #config.metadata.annotations != _|_ || #config.worker.autoscaling.annotations != _|_ {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations {
						(k): v
					}
				}
				if #config.worker.autoscaling.annotations != _|_ {
					for k, v in #config.worker.autoscaling.annotations {
						(k): v
					}
				}
			}
		}
	}
	spec: autoscalingv2.#HorizontalPodAutoscalerSpec & {
		scaleTargetRef: {
			apiVersion: "apps/v1"
			kind:       "Deployment"
			name:       "\(#config.metadata.name)-\(#config.worker.name)"
		}
		minReplicas: #config.worker.autoscaling.minReplicas
		maxReplicas: #config.worker.autoscaling.maxReplicas
		if len(#config.worker.autoscaling.metrics) > 0 {
			metrics: #config.worker.autoscaling.metrics
		}
		if len(#config.worker.autoscaling.metrics) == 0 {
			metrics: [
				if #config.worker.autoscaling.targetMemoryUtilizationPercentage != null {
					{
						type: "Resource"
						resource: {
							name: "memory"
							target: {
								type:               "Utilization"
								averageUtilization: #config.worker.autoscaling.targetMemoryUtilizationPercentage
							}
						}
					}
				},
				if #config.worker.autoscaling.targetCPUUtilizationPercentage != null {
					{
						type: "Resource"
						resource: {
							name: "cpu"
							target: {
								type:               "Utilization"
								averageUtilization: #config.worker.autoscaling.targetCPUUtilizationPercentage
							}
						}
					}
				},
			]
		}
		if len(#config.worker.autoscaling.behavior) > 0 {
			behavior: #config.worker.autoscaling.behavior
		}
	}
}
