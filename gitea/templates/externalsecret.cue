// SPDX-License-Identifier: Apache-2.0

package templates

#ExternalSecret: {
	#config: #Config

	apiVersion: #config.externalSecrets.apiVersion
	kind:       "ExternalSecret"
	metadata: {
		name:      "\(#config.#fullname)-admin"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: {
		refreshInterval: #config.externalSecrets.refreshInterval
		secretStoreRef: {
			name: #config.externalSecrets.secretStoreRef.name
			kind: #config.externalSecrets.secretStoreRef.kind
		}
		target: {
			name:           #config.admin.existingSecret
			creationPolicy: #config.externalSecrets.target.creationPolicy
		}
		data: #config.externalSecrets.data
	}
}
