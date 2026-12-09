// SPDX-License-Identifier: Apache-2.0

package templates

#ServiceMonitor: {
	#config: #Config

	apiVersion: "monitoring.coreos.com/v1"
	kind:       "ServiceMonitor"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			for k, v in #config.metrics.serviceMonitor.labels {
				(k): v
			}
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		selector: matchLabels: #config.#wordpressSelectorLabels
		endpoints: [
			{
				port:     "metrics"
				interval: #config.metrics.serviceMonitor.interval
			},
		]
	}
}
