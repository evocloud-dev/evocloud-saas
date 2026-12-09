// SPDX-License-Identifier: Apache-2.0

package templates

#HTTPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.gateway.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.gateway.annotations[k] == _|_ {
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
					if r.matches != _|_ {
						matches: r.matches
					}
					if r.filters != _|_ {
						filters: r.filters
					}
					if r.backendRefs != _|_ {
						backendRefs: r.backendRefs
					}
					if r.backendRefs == _|_ {
						backendRefs: [
							{
								name: "\(#config.#fullname)-http"
								port: #config.service.http.port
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
								type:  #config.gateway.pathType
								value: #config.gateway.path
							}
						},
					]
					backendRefs: [
						{
							name: "\(#config.#fullname)-http"
							port: #config.service.http.port
						},
					]
				},
			]
		}
	}
}
