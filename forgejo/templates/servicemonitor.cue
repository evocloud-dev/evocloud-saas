package templates

#ServiceMonitor: {
	#config: #Config

	apiVersion: "monitoring.coreos.com/v1"
	kind:       "ServiceMonitor"
	metadata: {
		name: #config.metadata.name
		if #config.gitea.metrics.serviceMonitor.namespace != "" {
			namespace: #config.gitea.metrics.serviceMonitor.namespace
		}
		if #config.gitea.metrics.serviceMonitor.namespace == "" {
			namespace: #config.metadata.namespace
		}
		labels: {
			#config.metadata.labels
			#config.gitea.metrics.serviceMonitor.additionalLabels
		}
	}
	spec: {
		selector: matchLabels: #config.selector.labels
		endpoints: [{
			port: "http"
		}]
	}
}
