package templates

import (
	"list"
)

#ServerRoute: {
	#config:    #Config
	#routeName: string
	#route:     #RouteConfig

	apiVersion: #route.apiVersion
	kind:       #route.kind
	metadata: {
		if #routeName == "main" {
			name: "\(#config.metadata.name)-\(#config.server.name)"
		}
		if #routeName != "main" {
			name: "\(#config.metadata.name)-\(#config.server.name)-\(#routeName)"
		}
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": #config.server.name
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
			for k, v in #route.labels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#route.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #route.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #route.annotations {
					(k): v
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
		rules: list.Concat([
			#route.additionalRules,
			if #route.httpsRedirect {
				[{
					filters: [{
						type: "RequestRedirect"
						requestRedirect: {
							scheme:     "https"
							statusCode: 301
						}
					}]
				}]
			},
			if !#route.httpsRedirect {
				[{
					backendRefs: [{
						group: ""
						kind:  "Service"
						name:  "\(#config.metadata.name)-\(#config.server.name)"
						if #route.https {
							port: #config.server.service.servicePortHttps
						}
						if !#route.https {
							port: #config.server.service.servicePortHttp
						}
						weight: 1
					}]
					if len(#route.filters) > 0 {
						filters: #route.filters
					}
					if #route.matches != _|_ {
						if len(#route.matches) > 0 {
							matches: #route.matches
						}
					}
					if #route.matches == _|_ {
						matches: [{
							path: {
								type:  "PathPrefix"
								value: #config.authentik.web.path
							}
						}]
					}
				}]
			},
		])
	}
}
