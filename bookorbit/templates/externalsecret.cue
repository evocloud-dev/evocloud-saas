package templates

#ExternalSecret: {
	#config: #Config

	externalSecret: {
		apiVersion: #config.externalSecrets.apiVersion
		kind:       "ExternalSecret"
		metadata: {
			name:      "\(#config.metadata.name)-credentials"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "secrets"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: {
			refreshInterval: #config.externalSecrets.refreshInterval
			secretStoreRef: {
				name: #config.externalSecrets.secretStoreRef.name
				kind: #config.externalSecrets.secretStoreRef.kind
			}
			target: {
				name:           #config.secrets.existingSecret
				creationPolicy: #config.externalSecrets.target.creationPolicy
			}
			data: #config.externalSecrets.data
		}
	}
}
