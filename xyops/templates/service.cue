package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#Service: corev1.#Service & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ || len(#config.service.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.service.annotations[k] == _|_ {(k): v}
				}
				for k, v in #config.service.annotations {(k): v}
			}
		}
	}
	spec: corev1.#ServiceSpec & {
		type:     #config.service.type
		selector: #config.selector.labels
		ports: [
			{
				name:       "http"
				port:       #config.service.port
				targetPort: "http"
				protocol:   corev1.#ProtocolTCP
			},
			if #config.xyops.httpsEnabled {
				name:       "https"
				port:       #config.service.httpsPort
				targetPort: "https"
				protocol:   corev1.#ProtocolTCP
			},
		]
	}
}
