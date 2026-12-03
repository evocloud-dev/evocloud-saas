// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#Service: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "wordpress"
		}
		if len(#config.#commonAnnotations) > 0 || len(#config.service.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.service.annotations[k] == _|_ {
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
		selector: #config.#wordpressSelectorLabels
		ports: [
			{
				name:       "http"
				port:       #config.service.port
				targetPort: "http"
				protocol:   "TCP"
			},
			if #config.metrics.enabled {
				{
					name:       "metrics"
					port:       #config.metrics.port
					targetPort: "metrics"
					protocol:   "TCP"
				}
			},
		]
	}
}
