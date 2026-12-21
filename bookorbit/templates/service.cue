package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#BookOrbitAppService: corev1.#Service & {
	#config: #Config
	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-app"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "core"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.app.service.type
		selector: #config.selector.labels & {
			"app.kubernetes.io/component": "core"
		}
		ports: [
			{
				name:       "http"
				port:       #config.app.service.port
				targetPort: "http"
				protocol:   "TCP"
			},
		]
	}
}
