package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ServiceAPI: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config._fullname)-api"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "api"
		}
		if len(#config._baseAnnotations) > 0 || len(#config.service.annotations) > 0 {
			annotations: {
				for k, v in #config._baseAnnotations if #config.service.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.service.annotations {
					(k): v
				}
			}
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.service.type
		if #config.service.ipFamilyPolicy != "" {
			ipFamilyPolicy: #config.service.ipFamilyPolicy
		}
		if len(#config.service.ipFamilies) > 0 {
			ipFamilies: #config.service.ipFamilies
		}
		ports: [
			{
				name:       "http"
				port:       #config.service.port
				targetPort: "http"
				protocol:   corev1.#ProtocolTCP
			},
		]
		selector: #config._selectorLabels & {
			"app.kubernetes.io/component": "api"
		}
	}
}

#ServiceConsole: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config._fullname)-console"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "console"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		ports: [
			{
				name:       "http"
				port:       #config.console.servicePort
				targetPort: "http"
				protocol:   corev1.#ProtocolTCP
			},
		]
		selector: #config._selectorLabels & {
			"app.kubernetes.io/component": "console"
		}
	}
}

#ServiceRealtime: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config._fullname)-realtime"
		namespace: #config.metadata.namespace
		labels: #config._labels & {
			"app.kubernetes.io/component": "realtime"
		}
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: corev1.#ServiceTypeClusterIP
		ports: [
			{
				name:       "http"
				port:       #config.realtime.servicePort
				targetPort: "http"
				protocol:   corev1.#ProtocolTCP
			},
		]
		selector: #config._selectorLabels & {
			"app.kubernetes.io/component": "realtime"
		}
	}
}
