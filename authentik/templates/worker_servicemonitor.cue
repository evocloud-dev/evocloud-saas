package templates

#WorkerServiceMonitor: {
	#config: #Config

	apiVersion: "monitoring.coreos.com/v1"
	kind:       "ServiceMonitor"
	metadata: {
		name: "\(#config.metadata.name)-\(#config.worker.name)"
		if #config.worker.metrics.serviceMonitor.namespace != "" {
			namespace: #config.worker.metrics.serviceMonitor.namespace
		}
		if #config.worker.metrics.serviceMonitor.namespace == "" && #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.worker.metrics.serviceMonitor.namespace == "" && #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "\(#config.worker.name)-metrics"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
			for k, v in #config.worker.metrics.serviceMonitor.selector if #config.worker.metrics.serviceMonitor.labels[k] == _|_ {
				(k): v
			}
			for k, v in #config.worker.metrics.serviceMonitor.labels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.worker.metrics.serviceMonitor.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.worker.metrics.serviceMonitor.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.worker.metrics.serviceMonitor.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		endpoints: [{
			port: #config.worker.metrics.service.portName
			if #config.worker.metrics.serviceMonitor.interval != "" {
				interval: #config.worker.metrics.serviceMonitor.interval
			}
			if #config.worker.metrics.serviceMonitor.scrapeTimeout != "" {
				scrapeTimeout: #config.worker.metrics.serviceMonitor.scrapeTimeout
			}
			path: "/metrics"
			if len(#config.worker.metrics.serviceMonitor.relabelings) > 0 {
				relabelings: #config.worker.metrics.serviceMonitor.relabelings
			}
			if len(#config.worker.metrics.serviceMonitor.metricRelabelings) > 0 {
				metricRelabelings: #config.worker.metrics.serviceMonitor.metricRelabelings
			}
			if #config.worker.metrics.serviceMonitor.scheme != "" {
				scheme: #config.worker.metrics.serviceMonitor.scheme
			}
			if len(#config.worker.metrics.serviceMonitor.tlsConfig) > 0 {
				tlsConfig: #config.worker.metrics.serviceMonitor.tlsConfig
			}
		}]
		namespaceSelector: matchNames: [
			if #config.global.namespaceOverride != "" {#config.global.namespaceOverride},
			if #config.global.namespaceOverride == "" {#config.metadata.namespace},
		]
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": "\(#config.worker.name)-metrics"
		}
	}
}
