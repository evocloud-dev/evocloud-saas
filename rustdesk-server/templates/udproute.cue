package templates

#UDPRoute: {
	#config:    #Config
	#route:     #Config.#UDPRouteConfig
	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "UDPRoute"
	metadata: {
		name: (#Config.#Trunc63 & {
			#in: [
				if #route.name != _|_ {
					if #route.name != "" {"\(#config._fullname)-\(#route.name)"}
				},
				#config._fullname,
			][0]
		}).out
		namespace: #config.metadata.namespace
		labels: {
			#config._labels
			if #route.labels != _|_ {
				for k, v in #route.labels {
					(k): v
				}
			}
		}
		if #config.metadata.annotations != _|_ || #route.annotations != _|_ {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations {
						(k): v
					}
				}
				if #route.annotations != _|_ {
					for k, v in #route.annotations {
						(k): v
					}
				}
			}
		}
	}
	spec: {
		if #route.parentRefs != _|_ {
			if len(#route.parentRefs) > 0 {
				parentRefs: #route.parentRefs
			}
		}
		rules: [
			if #route.rules != _|_ {
				if len(#route.rules) > 0 {
					for r in #route.rules {
						{
							if r.backendRefs != _|_ {
								if len(r.backendRefs) > 0 {
									backendRefs: r.backendRefs
								}
								if len(r.backendRefs) == 0 {
									backendRefs: [{
										name: #config._fullname
										port: #config.server.rendezvousPort
									}]
								}
							}
							if r.backendRefs == _|_ {
								backendRefs: [{
									name: #config._fullname
									port: #config.server.rendezvousPort
								}]
							}
						}
					}
				}
				if len(#route.rules) == 0 {
					{
						backendRefs: [{
							name: #config._fullname
							port: #config.server.rendezvousPort
						}]
					}
				}
			},
			if #route.rules == _|_ {
				{
					backendRefs: [{
						name: #config._fullname
						port: #config.server.rendezvousPort
					}]
				}
			},
		]
	}
}
