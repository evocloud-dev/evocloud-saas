package templates

import (
	policyv1 "k8s.io/api/policy/v1"
)

#ServerPDB: policyv1.#PodDisruptionBudget & {
	#config: #Config

	apiVersion: "policy/v1"
	kind:       "PodDisruptionBudget"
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
			for k, v in #config.server.pdb.labels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.server.pdb.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.server.pdb.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.server.pdb.annotations {
					(k): v
				}
			}
		}
	}
	spec: policyv1.#PodDisruptionBudgetSpec & {
		if #config.server.pdb.maxUnavailable != "" {
			maxUnavailable: #config.server.pdb.maxUnavailable
		}
		if #config.server.pdb.maxUnavailable == "" {
			if #config.server.pdb.minAvailable != "" {
				minAvailable: #config.server.pdb.minAvailable
			}
			if #config.server.pdb.minAvailable == "" {
				minAvailable: 0
			}
		}
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": #config.server.name
		}
	}
}
