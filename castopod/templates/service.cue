package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#Service: corev1.#Service & {
	#config: #Config

	let _merged = #MergeAnnotations & {
		if #config.metadata.annotations != _|_ {
			#common: #config.metadata.annotations
		}
		if #config.service.annotations != _|_ {
			#specific: #config.service.annotations
		}
	}

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if _merged.#hasAnnotations {
			annotations: _merged.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.service.type
		selector: {
			#config.selector.labels
			"app.kubernetes.io/component": "castopod"
		}
		ports: [
			{
				name:       "http"
				port:       #config.service.port
				targetPort: "http"
				protocol:   "TCP"
			},
		]
	}
}
