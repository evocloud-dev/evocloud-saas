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
		labels:    #config.#labels
		if len(#config.#commonAnnotations) > 0 || len(#config.pdb.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.pdb.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.pdb.annotations {
					(k): v
				}
			}
		}
	}
	spec: policyv1.#PodDisruptionBudgetSpec & {
		selector: matchLabels: #config.#wordpressSelectorLabels
		if #config.pdb.maxUnavailable != null {
			maxUnavailable: #config.pdb.maxUnavailable
		}
		if #config.pdb.maxUnavailable == null {
			minAvailable: #config.pdb.minAvailable
		}
	}
}
