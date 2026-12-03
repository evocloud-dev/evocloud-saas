package templates

#HTTPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      #config.components.routes.name
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.components.routes.labels { "\(k)": v }
			for k, v in #config.gatewayAPI.labels { "\(k)": v }
		}
		if len(#config.gatewayAPI.annotations) > 0 {
			annotations: #config.gatewayAPI.annotations
		}
	}
	spec: {
		parentRefs: #config.gatewayAPI.parentRefs
		if len(#config.gatewayAPI.hostnames) > 0 {
			hostnames: #config.gatewayAPI.hostnames
		}
		if len(#config.gatewayAPI.rules) > 0 {
			rules: [
				for r in #config.gatewayAPI.rules {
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
						if r.backend == "nginx" || r.backend == "api" {
							backendRefs: [{
								name: #config.components.nginx.name
								port: 80
							}]
						}
						if r.backend == "ui" {
							backendRefs: [{
								name: #config.components.ui.name
								port: 3000
							}]
						}
					}
				},
			]
		}
		if len(#config.gatewayAPI.rules) == 0 {
			rules: [
				for r in #config.#defaultHTTPRouteRules {
					if len(r.matches) > 0 {
						matches: r.matches
					}
					if len(r.filters) > 0 {
						filters: r.filters
					}
					if r.backend == "nginx" || r.backend == "api" {
						backendRefs: [{
							name: #config.components.nginx.name
							port: 80
						}]
					}
					if r.backend == "ui" {
						backendRefs: [{
							name: #config.components.ui.name
							port: 3000
						}]
					}
				},
			]
		}
	}
}

#HTTPRouteItemResource: {
	#config: #Config
	#route:  #HTTPRouteItem
	#index:  int

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name: [
			if #route.name != "" { "\(#config.metadata.name)-\(#route.name)" },
			"\(#config.components.routes.name)-\(#index)",
		][0]
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.components.routes.labels { "\(k)": v }
			for k, v in #route.labels { "\(k)": v }
		}
		if len(#route.annotations) > 0 {
			annotations: #route.annotations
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
						if r.backend == "nginx" || r.backend == "api" {
							backendRefs: [{
								name: #config.components.nginx.name
								port: 80
							}]
						}
						if r.backend == "ui" {
							backendRefs: [{
								name: #config.components.ui.name
								port: 3000
							}]
						}
					}
				},
			]
		}
		if len(#route.rules) == 0 {
			rules: [{
				backendRefs: [{
					name: #config.components.nginx.name
					port: 80
				}]
			}]
		}
	}
}
