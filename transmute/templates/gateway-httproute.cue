// SPDX-License-Identifier: Apache-2.0

package templates

#HTTPRoute: {
	#config: #Config
	#route:  _
	#index:  int

	let _name = {
		if #route.name != "" {
			"\(#config.metadata.name)-\(#route.name)"
		}
		if #route.name == "" && len(#config.gatewayAPI.httpRoutes) == 1 {
			#config.metadata.name
		}
		if #route.name == "" && len(#config.gatewayAPI.httpRoutes) > 1 {
			"\(#config.metadata.name)-\(#index)"
		}
	}

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      _name
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			if #route.labels != _|_ {
				#route.labels
			}
		}
		if #config.metadata.annotations != _|_ || (#route.annotations != _|_ && len(#route.annotations) > 0) {
			annotations: {
				if #config.metadata.annotations != _|_ {
					#config.metadata.annotations
				}
				if #route.annotations != _|_ && len(#route.annotations) > 0 {
					#route.annotations
				}
			}
		}
	}
	spec: {
		if len(#route.parentRefs) > 0 {
			parentRefs: #route.parentRefs
		}
		if len(#route.hostnames) > 0 {
			hostnames: #route.hostnames
		}
		if len(#route.rules) > 0 {
			rules: [
				for r in #route.rules {
					if len(r.matches) > 0 {
						matches: r.matches
					}
					if len(r.filters) > 0 {
						filters: r.filters
					}
					if r.timeouts != _|_ {
						timeouts: r.timeouts
					}
					if len(r.backendRefs) > 0 {
						backendRefs: r.backendRefs
					}
					if len(r.backendRefs) == 0 && !r.omitDefaultBackend {
						backendRefs: [
							{
								name: #config.metadata.name
								port: #config.service.port
							},
						]
					}
				},
			]
		}
		if len(#route.rules) == 0 {
			rules: [
				{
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
}
