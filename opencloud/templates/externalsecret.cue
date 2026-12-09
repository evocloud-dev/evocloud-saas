package templates

#ExternalSecret: {
	#config: #Config
	#item:   #config.#ExternalSecretItem

	_itemSuffix: [
		if #item.name != "" {#item.name},
		"bootstrap",
	][0]

	_name: [
		if #item.fullnameOverride != "" {#item.fullnameOverride},
		"\(#config._fullname)-\(_itemSuffix)",
	][0]

	apiVersion: "external-secrets.io/v1"
	kind:       "ExternalSecret"
	metadata: {
		name:      _name
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.metadata.labels if #item.labels[k] == _|_ {(k): v}
			#item.labels
		}
		if len(#config.commonAnnotations) > 0 || len(#item.annotations) > 0 {
			annotations: {
				for k, v in #config.commonAnnotations if #item.annotations[k] == _|_ {(k): v}
				#item.annotations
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
			if #item.spec.target != _|_ {
				for k, v in #item.spec.target if k != "name" {
					(k): v
				}
				name: [
					if #item.spec.target.name != _|_ if #item.spec.target.name != "" {#item.spec.target.name},
					_name,
				][0]
			}
			if #item.spec.target == _|_ {
				name: _name
			}
		}
	}
}
