package templates

#HAProxyHTTPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      "\(#config.metadata.name)-haproxy"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "haproxy"
		}
		if len(#config.haproxy.gateway.annotations) > 0 {
			annotations: #config.haproxy.gateway.annotations
		}
	}
	spec: {
		parentRefs: [
			for r in #config.haproxy.gateway.parentRefs {
				name: r.name
				if r.namespace != _|_ && r.namespace != "" {
					namespace: r.namespace
				}
			},
		]
		hostnames: #config.haproxy.gateway.hostnames
		rules: [
			{
				matches: [
					for p in #config.haproxy.gateway.paths {
						path: {
							type:  "PathPrefix"
							value: p
						}
					},
				]
				backendRefs: [
					{
						name: "\(#config.metadata.name)-haproxy"
						port: #config.haproxy.service.port
					},
				]
			},
		]
	}
}
