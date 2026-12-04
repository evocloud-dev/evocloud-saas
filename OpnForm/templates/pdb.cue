package templates

import (
	policyv1 "k8s.io/api/policy/v1"
)

#APIPodDisruptionBudget: policyv1.#PodDisruptionBudget & {
	#config: #Config

	apiVersion: "policy/v1"
	kind:       "PodDisruptionBudget"
	metadata:   #config.components.api
	spec: policyv1.#PodDisruptionBudgetSpec & {
		minAvailable: #config.api.podDisruptionBudget.minAvailable
		selector: matchLabels: #config.components.api.#LabelSelector
	}
}

#UIPodDisruptionBudget: policyv1.#PodDisruptionBudget & {
	#config: #Config

	apiVersion: "policy/v1"
	kind:       "PodDisruptionBudget"
	metadata:   #config.components.ui
	spec: policyv1.#PodDisruptionBudgetSpec & {
		minAvailable: #config.ui.podDisruptionBudget.minAvailable
		selector: matchLabels: #config.components.ui.#LabelSelector
	}
}

#NginxPodDisruptionBudget: policyv1.#PodDisruptionBudget & {
	#config: #Config

	apiVersion: "policy/v1"
	kind:       "PodDisruptionBudget"
	metadata:   #config.components.nginx
	spec: policyv1.#PodDisruptionBudgetSpec & {
		minAvailable: #config.nginx.podDisruptionBudget.minAvailable
		selector: matchLabels: #config.components.nginx.#LabelSelector
	}
}
