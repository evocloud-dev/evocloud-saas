package templates

#ServerServiceMonitor: {
	#config: #Config

	apiVersion: "monitoring.coreos.com/v1"
	kind:       "ServiceMonitor"
	metadata: {
		name: "\(#config.metadata.name)-\(#config.server.name)"
		if #config.server.metrics.serviceMonitor.namespace != "" {
			namespace: #config.server.metrics.serviceMonitor.namespace
		}
		if #config.server.metrics.serviceMonitor.namespace == "" && #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.server.metrics.serviceMonitor.namespace == "" && #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "\(#config.server.name)-metrics"
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
			for k, v in #config.server.metrics.serviceMonitor.selector if #config.server.metrics.serviceMonitor.labels[k] == _|_ {
				(k): v
			}
			for k, v in #config.server.metrics.serviceMonitor.labels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.server.metrics.serviceMonitor.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.server.metrics.serviceMonitor.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.server.metrics.serviceMonitor.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		endpoints: [{
			port: #config.server.metrics.service.portName
			if #config.server.metrics.serviceMonitor.interval != "" {
				interval: #config.server.metrics.serviceMonitor.interval
			}
			if #config.server.metrics.serviceMonitor.scrapeTimeout != "" {
				scrapeTimeout: #config.server.metrics.serviceMonitor.scrapeTimeout
			}
			path: "/metrics"
			if len(#config.server.metrics.serviceMonitor.relabelings) > 0 {
				relabelings: #config.server.metrics.serviceMonitor.relabelings
			}
			if len(#config.server.metrics.serviceMonitor.metricRelabelings) > 0 {
				metricRelabelings: #config.server.metrics.serviceMonitor.metricRelabelings
			}
			if #config.server.metrics.serviceMonitor.scheme != "" {
				scheme: #config.server.metrics.serviceMonitor.scheme
			}
			if len(#config.server.metrics.serviceMonitor.tlsConfig) > 0 {
				tlsConfig: #config.server.metrics.serviceMonitor.tlsConfig
			}
		}]
		namespaceSelector: matchNames: [
			if #config.global.namespaceOverride != "" {#config.global.namespaceOverride},
			if #config.global.namespaceOverride == "" {#config.metadata.namespace},
		]
		selector: matchLabels: #config.selector.labels & {
			"app.kubernetes.io/component": "\(#config.server.name)-metrics"
		}
	}
}
