// SPDX-License-Identifier: Apache-2.0

package templates

#ClientSettingsPolicy: {
	#config: #Config

	apiVersion: "gateway.nginx.org/v1alpha1"
	kind:       "ClientSettingsPolicy"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.gateway.clientSettingsPolicy.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.gateway.clientSettingsPolicy.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.gateway.clientSettingsPolicy.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.gateway.clientSettingsPolicy.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		if len(#config.gateway.clientSettingsPolicy.targetRef) > 0 {
			targetRef: #config.gateway.clientSettingsPolicy.targetRef
		}
		if len(#config.gateway.clientSettingsPolicy.targetRef) == 0 {
			targetRef: {
				group: "gateway.networking.k8s.io"
				kind:  "HTTPRoute"
				name:  #config.#fullname
			}
		}
		body: #config.gateway.clientSettingsPolicy.body
	}
}
