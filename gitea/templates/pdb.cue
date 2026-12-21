// SPDX-License-Identifier: Apache-2.0

package templates

import (
	policyv1 "k8s.io/api/policy/v1"
)

#PodDisruptionBudget: policyv1.#PodDisruptionBudget & {
	#config: #Config

	apiVersion: "policy/v1"
	kind:       "PodDisruptionBudget"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		selector: matchLabels: #config.selector.labels
		if #config.podDisruptionBudget.minAvailable != _|_ {
			minAvailable: #config.podDisruptionBudget.minAvailable
		}
		if #config.podDisruptionBudget.maxUnavailable != _|_ {
			maxUnavailable: #config.podDisruptionBudget.maxUnavailable
		}
	}
}
