package templates

import (
	policyv1 "k8s.io/api/policy/v1"
)

#WorkerPDB: policyv1.#PodDisruptionBudget & {
	#config: #Config

	apiVersion: "policy/v1"
	kind:       "PodDisruptionBudget"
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
			for k, v in #config.worker.pdb.labels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.worker.pdb.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.worker.pdb.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.worker.pdb.annotations {
					(k): v
				}
			}
		}
	}
	spec: policyv1.#PodDisruptionBudgetSpec & {
		if #config.worker.pdb.maxUnavailable != "" {
			maxUnavailable: #config.worker.pdb.maxUnavailable
		}
		if #config.worker.pdb.maxUnavailable == "" {
			if #config.worker.pdb.minAvailable != "" {
				minAvailable: #config.worker.pdb.minAvailable
			}
			if #config.worker.pdb.minAvailable == "" {
				minAvailable: 0
			}
		}
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": #config.worker.name
		}
	}
}
