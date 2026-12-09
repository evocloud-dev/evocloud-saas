package templates

#HTTPRoute: {
	#config: #Config
	#route:  #HTTPRouteConfig
	#name:   string

	let _merged = #MergeAnnotations & {
		if #config.metadata.annotations != _|_ {
			#common: #config.metadata.annotations
		}
		if #route.annotations != _|_ {
			#specific: #route.annotations
		}
	}

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      #name
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			if #route.labels != _|_ {
				#route.labels
			}
		}
		if _merged.#hasAnnotations {
			annotations: _merged.annotations
		}
	}
	spec: {
		parentRefs: #route.parentRefs
		if len(#route.hostnames) > 0 {
			hostnames: #route.hostnames
		}
		if len(#route.rules) > 0 {
			rules: [
				for r in #route.rules {
					if r.matches != _|_ {
						matches: r.matches
					}
					if r.filters != _|_ {
						filters: r.filters
					}
					if r.backendRefs != _|_ {
						backendRefs: r.backendRefs
					}
					if r.backendRefs == _|_ && !r.omitDefaultBackend {
						backendRefs: [{
							name: #config.metadata.name
							port: #config.service.port
						}]
					}
				},
			]
		}
		if len(#route.rules) == 0 {
			rules: [{
				backendRefs: [{
					name: #config.metadata.name
					port: #config.service.port
				}]
			}]
		}
	}
}
