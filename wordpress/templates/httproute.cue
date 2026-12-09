// SPDX-License-Identifier: Apache-2.0

package templates

#HTTPRoute: {
	#config: #Config

	apiVersion: #config.gatewayAPI.apiVersion
	kind:       "HTTPRoute"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.#labels
		if len(#config.#commonAnnotations) > 0 || len(#config.gatewayAPI.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.gatewayAPI.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.gatewayAPI.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		parentRefs: #config.gatewayAPI.parentRefs
		if len(#config.gatewayAPI.hostnames) > 0 {
			hostnames: #config.gatewayAPI.hostnames
		}
		rules: [
			{
				matches: #config.gatewayAPI.matches
				backendRefs: [
					{
						name: #config.#fullname
						port: #config.service.port
					},
				]
			},
		]
	}
}
