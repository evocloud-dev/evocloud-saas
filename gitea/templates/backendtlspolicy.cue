// SPDX-License-Identifier: Apache-2.0

package templates

#BackendTLSPolicy: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "BackendTLSPolicy"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.gateway.backendTLSPolicy.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.gateway.backendTLSPolicy.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.gateway.backendTLSPolicy.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.gateway.backendTLSPolicy.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		if len(#config.gateway.backendTLSPolicy.targetRefs) > 0 {
			targetRefs: #config.gateway.backendTLSPolicy.targetRefs
		}
		if len(#config.gateway.backendTLSPolicy.targetRefs) == 0 {
			targetRefs: [
				{
					group: ""
					kind:  "Service"
					name:  "\(#config.#fullname)-http"
				},
			]
		}
		validation: #config.gateway.backendTLSPolicy.validation
	}
}
