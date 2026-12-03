package templates

#ExternalSecret: {
	#config: #Config
	#item:   #ExternalSecretItem

	apiVersion: "external-secrets.io/v1"
	kind:       "ExternalSecret"
	metadata: {
		name: [
			if #item.name != "" { "\(#config.metadata.name)-\(#item.name)" },
			#config.components.externalSecret.name,
		][0]
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.components.externalSecret.labels { "\(k)": v }
			for k, v in #item.labels { "\(k)": v }
		}
		if len(#item.annotations) > 0 {
			annotations: #item.annotations
		}
	}
	spec: {
		for k, v in #item.spec if k != "refreshInterval" && k != "target" {
			"\(k)": v
		}
		refreshInterval: [
			if #item.spec.refreshInterval != _|_ && #item.spec.refreshInterval != "" { #item.spec.refreshInterval },
			#config.externalSecrets.refreshInterval,
		][0]
		target: {
			if #item.spec.target != _|_ {
				for k, v in #item.spec.target if k != "name" {
					"\(k)": v
				}
			}
			name: [
				if #item.spec.target != _|_ && #item.spec.target.name != _|_ && #item.spec.target.name != "" { #item.spec.target.name },
				if #item.name != "" { "\(#config.metadata.name)-\(#item.name)" },
				#config.components.secret.name,
			][0]
		}
	}
}
