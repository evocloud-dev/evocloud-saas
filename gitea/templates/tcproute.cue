// SPDX-License-Identifier: Apache-2.0

package templates

#TCPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "TCPRoute"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.gateway.tcpRoute.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.gateway.tcpRoute.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.gateway.tcpRoute.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.gateway.tcpRoute.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		parentRefs: #config.gateway.tcpRoute.parentRefs
		if len(#config.gateway.tcpRoute.rules) > 0 {
			rules: #config.gateway.tcpRoute.rules
		}
		if len(#config.gateway.tcpRoute.rules) == 0 {
			rules: [
				{
					backendRefs: [
						{
							group:  ""
							kind:   "Service"
							name:   "\(#config.#fullname)-ssh"
							port:   #config.service.ssh.port
							weight: 1
						},
					]
				},
			]
		}
	}
}
