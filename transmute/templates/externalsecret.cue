// SPDX-License-Identifier: Apache-2.0

package templates

#ExternalSecret: {
	#config: #Config
	#item:   _
	#index:  int

	let _name = {
		if #item.fullnameOverride != "" {
			#item.fullnameOverride
		}
		if #item.fullnameOverride == "" && #item.name != "" {
			"\(#config.metadata.name)-\(#item.name)"
		}
		if #item.fullnameOverride == "" && #item.name == "" && #index > 0 {
			"\(#config.metadata.name)-\(#index)"
		}
		if #item.fullnameOverride == "" && #item.name == "" && #index == 0 {
			#config._secretName
		}
	}

	apiVersion: #config.externalSecrets.apiVersion
	kind:       "ExternalSecret"
	metadata: {
		name:      _name
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			if #item.labels != _|_ {
				#item.labels
			}
		}
		if #config.metadata.annotations != _|_ || #item.annotations != _|_ {
			annotations: {
				if #config.metadata.annotations != _|_ {
					#config.metadata.annotations
				}
				if #item.annotations != _|_ {
					#item.annotations
				}
			}
		}
	}
	spec: #item.spec & {
		if #item.spec.refreshInterval == _|_ {
			refreshInterval: #config.externalSecrets.refreshInterval
		}
		if #item.spec.target == _|_ {
			target: {
				name: _name
			}
		}
		if #item.spec.target != _|_ {
			if #item.spec.target.name == _|_ {
				target: {
					name: _name
				}
			}
		}
	}
}
