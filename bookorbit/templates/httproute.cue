package templates

#BookOrbitAppHTTPRoute: {
	#config: #Config
	httpRoute: {
		apiVersion: "gateway.networking.k8s.io/v1"
		kind:       "HTTPRoute"
		metadata: {
			name:      "\(#config.metadata.name)-app"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "core"
			}
			annotations: #config.httpRoute.annotations
		}
		spec: {
			parentRefs: [
				for ref in #config.httpRoute.parentRefs {
					name: ref.name
					if ref.namespace != "" {
						namespace: ref.namespace
					}
					if ref.sectionName != "" {
						sectionName: ref.sectionName
					}
				},
			]
			if len(#config.httpRoute.hostnames) > 0 {
				hostnames: #config.httpRoute.hostnames
			}
			rules: [
				for r in #config.httpRoute.rules {
					matches: [
						for m in r.matches {
							path: {
								type:  m.path.type
								value: m.path.value
							}
						},
					]
					backendRefs: [
						{
							name: "\(#config.metadata.name)-app"
							port: #config.app.service.port
						},
					]
				},
			]
		}
	}
}
