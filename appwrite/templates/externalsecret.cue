package templates

#ExternalSecret: {
	#config: #Config

	apiVersion: #config.externalSecrets.apiVersion
	kind:       "ExternalSecret"
	metadata: {
		name:      "\(#config._fullname)-credentials"
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: {
		refreshInterval: #config.externalSecrets.refreshInterval
		secretStoreRef: {
			name: #config.externalSecrets.secretStoreRef.name
			kind: #config.externalSecrets.secretStoreRef.kind
		}
		target: {
			name:           #config.appwrite.existingSecret
			creationPolicy: #config.externalSecrets.target.creationPolicy
		}
		data: #config.externalSecrets.data
	}
}
