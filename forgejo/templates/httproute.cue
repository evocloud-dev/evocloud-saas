package templates

#HTTPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.httpRoute.annotations) > 0 {
			annotations: #config.httpRoute.annotations
		}
	}
	spec: {
		if len(#config.httpRoute.parentRefs) > 0 {
			parentRefs: #config.httpRoute.parentRefs
		}
		if len(#config.httpRoute.hostnames) > 0 {
			hostnames: #config.httpRoute.hostnames
		}
		rules: [{
			matches: [{
				path: #config.httpRoute.matches.path
			}]
			if len(#config.httpRoute.matches.timeouts) > 0 {
				timeouts: #config.httpRoute.matches.timeouts
			}
			backendRefs: [{
				kind: "Service"
				name: "\(#config.metadata.name)-http"
				port: #config.httpRoute.port
			}]
			if len(#config.httpRoute.filters) > 0 {
				filters: #config.httpRoute.filters
			}
		}]
	}
}
