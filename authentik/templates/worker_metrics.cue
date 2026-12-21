package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#WorkerMetricsService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name: "\(#config.metadata.name)-\(#config.worker.name)-metrics"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "\(#config.worker.name)-metrics"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
			for k, v in #config.worker.metrics.service.labels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || #config.global.addPrometheusAnnotations || len(#config.worker.metrics.service.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.worker.metrics.service.annotations[k] == _|_ {
						(k): v
					}
				}
				if #config.global.addPrometheusAnnotations && #config.worker.metrics.service.annotations["prometheus.io/port"] == _|_ {
					"prometheus.io/port": "\(#config.worker.metrics.service.servicePort)"
				}
				if #config.global.addPrometheusAnnotations && #config.worker.metrics.service.annotations["prometheus.io/scrape"] == _|_ {
					"prometheus.io/scrape": "true"
				}
				for k, v in #config.worker.metrics.service.annotations {
					(k): v
				}
			}
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.worker.metrics.service.type
		if #config.worker.metrics.service.clusterIP != "" && #config.worker.metrics.service.type == "ClusterIP" {
			clusterIP: #config.worker.metrics.service.clusterIP
		}
		ports: [{
			name:       #config.worker.metrics.service.portName
			protocol:   "TCP"
			port:       #config.worker.metrics.service.servicePort
			targetPort: "metrics"
		}]
		selector: #config.selector.labels & {
			"app.kubernetes.io/component": #config.worker.name
		}
	}
}
