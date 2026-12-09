package templates

#HTTPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      #config._fullname
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 || len(#config.gateway.annotations) > 0 {
			annotations: {
				for k, v in #config._baseAnnotations if #config.gateway.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.gateway.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		parentRefs: #config.gateway.parentRefs
		if len(#config.gateway.hostnames) > 0 {
			hostnames: #config.gateway.hostnames
		}
		if len(#config.gateway.rules) > 0 {
			rules: [
				for r in #config.gateway.rules {
					for k, v in r if k != "backendRefs" {
						(k): v
					}
					if r.backendRefs != _|_ {
						backendRefs: [
							for b in r.backendRefs {
								for bk, bv in b if bk != "name" {
									(bk): bv
								}
								if b.name == "api" || b.name == "console" || b.name == "realtime" {
									name: "\(#config._fullname)-\(b.name)"
								}
								if b.name != "api" && b.name != "console" && b.name != "realtime" {
									name: b.name
								}
							},
						]
					}
				},
			]
		}
		if len(#config.gateway.rules) == 0 {
			rules: [
				{
					matches: [
						{
							path: {
								type:  "PathPrefix"
								value: "/v1/realtime"
							}
						},
					]
					backendRefs: [
						{
							name: "\(#config._fullname)-realtime"
							port: #config.realtime.servicePort
						},
					]
				},
				{
					matches: [
						{
							path: {
								type:  "PathPrefix"
								value: "/v1"
							}
						},
					]
					backendRefs: [
						{
							name: "\(#config._fullname)-api"
							port: #config.service.port
						},
					]
				},
				{
					matches: [
						{
							path: {
								type:  "PathPrefix"
								value: "/"
							}
						},
					]
					backendRefs: [
						{
							name: "\(#config._fullname)-console"
							port: #config.console.servicePort
						},
					]
				},
			]
		}
	}
}
