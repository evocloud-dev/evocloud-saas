package templates

#ExternalSecret: {
	#config:    #Config
	#item:      #Config.#ExternalSecretItem
	apiVersion: "external-secrets.io/v1"
	kind:       "ExternalSecret"
	metadata: {
		name: (#Config.#Trunc63 & {
			#in: [
				if #item.fullnameOverride != _|_ {
					if #item.fullnameOverride != "" {#item.fullnameOverride}
				},
				if #item.name != _|_ {
					if #item.name != "" {"\(#config._fullname)-\(#item.name)"}
				},
				#config._fullname,
			][0]
		}).out
		namespace: #config.metadata.namespace
		labels: {
			#config._labels
			if #item.labels != _|_ {
				for k, v in #item.labels {
					(k): v
				}
			}
		}
		if #config.metadata.annotations != _|_ || #item.annotations != _|_ {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations {
						(k): v
					}
				}
				if #item.annotations != _|_ {
					for k, v in #item.annotations {
						(k): v
					}
				}
			}
		}
	}
	spec: {
		for k, v in #item.spec if k != "target" {
			(k): v
		}
		if #item.spec.refreshInterval == _|_ && #config.externalSecrets.refreshInterval != "" {
			refreshInterval: #config.externalSecrets.refreshInterval
		}
		target: {
			if #item.spec.target == _|_ {
				name: metadata.name
			}
			if #item.spec.target != _|_ {
				for k, v in #item.spec.target {
					(k): v
				}
				if #item.spec.target.name == _|_ {
					name: metadata.name
				}
				if #item.spec.target.name != _|_ {
					if #item.spec.target.name == "" {
						name: metadata.name
					}
				}
			}
		}
	}
}
