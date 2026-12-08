package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ServiceAccount: corev1.#ServiceAccount & {
	#config: #Config

	let _merged = #MergeAnnotations & {
		if #config.metadata.annotations != _|_ {
			#common: #config.metadata.annotations
		}
		if #config.serviceAccount.annotations != _|_ {
			#specific: #config.serviceAccount.annotations
		}
	}

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      #config._serviceAccountName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if _merged.#hasAnnotations {
			annotations: _merged.annotations
		}
	}
}
