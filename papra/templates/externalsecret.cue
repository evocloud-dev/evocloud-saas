// SPDX-License-Identifier: Apache-2.0
package templates

#ExternalSecret: {
	#config: #Config
	#item:   #ExternalSecretItem

	let _itemSuffix = [
		if #item.name != "" { #item.name },
		"auth",
	][0]

	let _externalSecretName = [
		if #item.fullnameOverride != "" { (#TruncateName & {#in: #item.fullnameOverride, #max: 63}).out },
		(#TruncateName & {#in: "\((#TruncateName & {#in: #config.#fullname, #max: 40}).out)-\(_itemSuffix)", #max: 63}).out,
	][0]

	apiVersion: "external-secrets.io/v1"
	kind:       "ExternalSecret"
	metadata: {
		name:      _externalSecretName
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.metadata.labels { "\(k)": v }
			for k, v in #item.labels { "\(k)": v }
		}
		if #config.metadata.annotations != _|_ || len(#item.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations { "\(k)": v }
				}
				for k, v in #item.annotations { "\(k)": v }
			}
		}
	}
	spec: {
		for k, v in #item.spec if k != "refreshInterval" && k != "target" {
			"\(k)": v
		}
		refreshInterval: [
			if #item.spec.refreshInterval != _|_ if #item.spec.refreshInterval != "" { #item.spec.refreshInterval },
			#config.externalSecrets.refreshInterval,
		][0]
		target: {
			if #item.spec.target != _|_ {
				for k, v in #item.spec.target if k != "name" {
					"\(k)": v
				}
			}
			name: [
				if #item.spec.target != _|_ if #item.spec.target.name != _|_ if #item.spec.target.name != "" { #item.spec.target.name },
				_externalSecretName,
			][0]
		}
	}
}
