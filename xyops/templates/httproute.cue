package templates

#HTTPRoute: {
	#config:    #Config
	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ || len(#config.httpRoute.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.httpRoute.annotations[k] == _|_ {(k): v}
				}
				for k, v in #config.httpRoute.annotations {(k): v}
			}
		}
	}
	spec: {
		parentRefs: #config.httpRoute.parentRefs
		if len(#config.httpRoute.hostnames) > 0 {
			hostnames: #config.httpRoute.hostnames
		}
		rules: [
			{
				matches: #config.httpRoute.matches
				if len(#config.httpRoute.filters) > 0 {
					filters: #config.httpRoute.filters
				}
				backendRefs: [
					{
						name: #config.metadata.name
						port: #config.service.port
					},
				]
			},
		]
	}
}
