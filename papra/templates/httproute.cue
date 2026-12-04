// SPDX-License-Identifier: Apache-2.0
package templates

#HTTPRoute: {
	#config: #Config
	#route:  #HTTPRouteItem
	#index:  int

	let _routeName = [
		if #route.name != "" { (#TruncateName & {#in: #route.name, #max: 63}).out },
		if #index > 0 { "\((#TruncateName & {#in: #config.#fullname, #max: 55}).out)-\(#index)" },
		#config.#fullname,
	][0]

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      _routeName
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.metadata.labels { "\(k)": v }
			for k, v in #route.labels { "\(k)": v }
		}
		if #config.metadata.annotations != _|_ || len(#route.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations { "\(k)": v }
				}
				for k, v in #route.annotations { "\(k)": v }
			}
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
					if len(r.matches) > 0 {
						matches: r.matches
					}
					if len(r.filters) > 0 {
						filters: r.filters
					}
					if len(r.backendRefs) > 0 {
						backendRefs: r.backendRefs
					}
					if len(r.backendRefs) == 0 && !r.omitDefaultBackend {
						backendRefs: [{
							name: #config.#fullname
							port: #config.service.port
						}]
					}
				},
			]
		}
		if len(#route.rules) == 0 {
			rules: [{
				backendRefs: [{
					name: #config.#fullname
					port: #config.service.port
				}]
			}]
		}
	}
}
