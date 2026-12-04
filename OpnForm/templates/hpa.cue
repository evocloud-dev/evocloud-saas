package templates

import (
	autoscalingv2 "k8s.io/api/autoscaling/v2"
)

#APIHorizontalPodAutoscaler: autoscalingv2.#HorizontalPodAutoscaler & {
	#config: #Config

	apiVersion: "autoscaling/v2"
	kind:       "HorizontalPodAutoscaler"
	metadata:   #config.components.api
	spec: autoscalingv2.#HorizontalPodAutoscalerSpec & {
		scaleTargetRef: {
			apiVersion: "apps/v1"
			kind:       "Deployment"
			name:       #config.components.api.name
		}
		minReplicas: #config.api.autoscaling.minReplicas
		maxReplicas: #config.api.autoscaling.maxReplicas
		metrics: [
			{
				type: "Resource"
				resource: {
					name: "cpu"
					target: {
						type:               "Utilization"
						averageUtilization: #config.api.autoscaling.targetCPUUtilizationPercentage
					}
				}
			},
		]
	}
}

#UIHorizontalPodAutoscaler: autoscalingv2.#HorizontalPodAutoscaler & {
	#config: #Config

	apiVersion: "autoscaling/v2"
	kind:       "HorizontalPodAutoscaler"
	metadata:   #config.components.ui
	spec: autoscalingv2.#HorizontalPodAutoscalerSpec & {
		scaleTargetRef: {
			apiVersion: "apps/v1"
			kind:       "Deployment"
			name:       #config.components.ui.name
		}
		minReplicas: #config.ui.autoscaling.minReplicas
		maxReplicas: #config.ui.autoscaling.maxReplicas
		metrics: [
			{
				type: "Resource"
				resource: {
					name: "cpu"
					target: {
						type:               "Utilization"
						averageUtilization: #config.ui.autoscaling.targetCPUUtilizationPercentage
					}
				}
			},
		]
	}
}

#NginxHorizontalPodAutoscaler: autoscalingv2.#HorizontalPodAutoscaler & {
	#config: #Config

	apiVersion: "autoscaling/v2"
	kind:       "HorizontalPodAutoscaler"
	metadata:   #config.components.nginx
	spec: autoscalingv2.#HorizontalPodAutoscalerSpec & {
		scaleTargetRef: {
			apiVersion: "apps/v1"
			kind:       "Deployment"
			name:       #config.components.nginx.name
		}
		minReplicas: #config.nginx.autoscaling.minReplicas
		maxReplicas: #config.nginx.autoscaling.maxReplicas
		metrics: [
			{
				type: "Resource"
				resource: {
					name: "cpu"
					target: {
						type:               "Utilization"
						averageUtilization: #config.nginx.autoscaling.targetCPUUtilizationPercentage
					}
				}
			},
		]
	}
}
