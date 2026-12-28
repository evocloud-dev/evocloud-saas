package templates

#HTTPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.httpRoute.annotations != _|_ && len(#config.httpRoute.annotations) > 0 {
			annotations: #config.httpRoute.annotations
		}
	}
	spec: {
		if len(#config.httpRoute.parentRefs) > 0 {
			parentRefs: [
				for p in #config.httpRoute.parentRefs {
					name: p.name
					if p.namespace != _|_ && p.namespace != "" {
						namespace: p.namespace
					}
					if p.group != _|_ && p.group != "" {
						group: p.group
					}
					if p.kind != _|_ && p.kind != "" {
						kind: p.kind
					}
					if p.sectionName != _|_ && p.sectionName != "" {
						sectionName: p.sectionName
					}
					if p.port != _|_ {
						port: p.port
					}
				},
			]
		}
		if len(#config.httpRoute.hostnames) > 0 {
			hostnames: #config.httpRoute.hostnames
		}
		rules: [{
			matches: [{
				path: {
					type:  "PathPrefix"
					value: #config.httpRoute.pathPrefix
				}
			}]
			backendRefs: [{
				name: #config.metadata.name
				port: #config.service.port
			}]
		}]
	}
}
