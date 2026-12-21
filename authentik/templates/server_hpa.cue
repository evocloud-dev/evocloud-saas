package templates

import (
	autoscalingv2 "k8s.io/api/autoscaling/v2"
)

#ServerHPA: autoscalingv2.#HorizontalPodAutoscaler & {
	#config: #Config

	apiVersion: "autoscaling/v2"
	kind:       "HorizontalPodAutoscaler"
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
		if #config.metadata.annotations != _|_ || #config.server.autoscaling.annotations != _|_ {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations {
						(k): v
					}
				}
				if #config.server.autoscaling.annotations != _|_ {
					for k, v in #config.server.autoscaling.annotations {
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
			name:       "\(#config.metadata.name)-\(#config.server.name)"
		}
		minReplicas: #config.server.autoscaling.minReplicas
		maxReplicas: #config.server.autoscaling.maxReplicas
		if len(#config.server.autoscaling.metrics) > 0 {
			metrics: #config.server.autoscaling.metrics
		}
		if len(#config.server.autoscaling.metrics) == 0 {
			metrics: [
				if #config.server.autoscaling.targetMemoryUtilizationPercentage != null {
					{
						type: "Resource"
						resource: {
							name: "memory"
							target: {
								type:               "Utilization"
								averageUtilization: #config.server.autoscaling.targetMemoryUtilizationPercentage
							}
						}
					}
				},
				if #config.server.autoscaling.targetCPUUtilizationPercentage != null {
					{
						type: "Resource"
						resource: {
							name: "cpu"
							target: {
								type:               "Utilization"
								averageUtilization: #config.server.autoscaling.targetCPUUtilizationPercentage
							}
						}
					}
				},
			]
		}
		if len(#config.server.autoscaling.behavior) > 0 {
			behavior: #config.server.autoscaling.behavior
		}
	}
}
