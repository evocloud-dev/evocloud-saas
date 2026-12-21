// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#MetricsSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.#fullname)-metrics"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	type: "Opaque"
	stringData: {
		token: #config.gitea.metrics.token
	}
}

#ServiceMonitor: {
	#config: #Config

	apiVersion: "monitoring.coreos.com/v1"
	kind:       "ServiceMonitor"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.gitea.metrics.serviceMonitor.additionalLabels
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		selector: matchLabels: #config.selector.labels
		endpoints: [
			{
				port: "http"
				if #config.gitea.metrics.serviceMonitor.interval != "" {
					interval: #config.gitea.metrics.serviceMonitor.interval
				}
				if len(#config.gitea.metrics.serviceMonitor.relabelings) > 0 {
					relabelings: #config.gitea.metrics.serviceMonitor.relabelings
				}
				if #config.gitea.metrics.serviceMonitor.scheme != "" {
					scheme: #config.gitea.metrics.serviceMonitor.scheme
				}
				if #config.gitea.metrics.serviceMonitor.scrapeTimeout != "" {
					scrapeTimeout: #config.gitea.metrics.serviceMonitor.scrapeTimeout
				}
				if len(#config.gitea.metrics.serviceMonitor.tlsConfig) > 0 {
					tlsConfig: #config.gitea.metrics.serviceMonitor.tlsConfig
				}
				if #config.gitea.metrics.token != "" {
					authorization: {
						type: "Bearer"
						credentials: {
							name:     "\(#config.#fullname)-metrics"
							key:      "token"
							optional: false
						}
					}
				}
			},
		]
	}
}
