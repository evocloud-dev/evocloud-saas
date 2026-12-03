// SPDX-License-Identifier: Apache-2.0

package templates

#ExternalSecretDataItem: {
	#secretKey: string
	#remoteRef: #Config.#ExternalSecretRemoteRef

	secretKey: #secretKey
	remoteRef: {
		key: #remoteRef.key & !=""
		if #remoteRef.property != _|_ {
			property: #remoteRef.property
		}
		if #remoteRef.version != _|_ {
			version: #remoteRef.version
		}
		if #remoteRef.decodingStrategy != _|_ {
			decodingStrategy: #remoteRef.decodingStrategy
		}
		if #remoteRef.conversionStrategy != _|_ {
			conversionStrategy: #remoteRef.conversionStrategy
		}
	}
}

#AdminExternalSecret: {
	#config: #Config

	apiVersion: #config.externalSecrets.apiVersion
	kind:       "ExternalSecret"
	metadata: {
		name:      #config.#adminSecretName
		namespace: #config.metadata.namespace
		labels:    #config.#labels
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
			name:           #config.#adminSecretName
			creationPolicy: #config.externalSecrets.target.creationPolicy
		}
		data: [
			#ExternalSecretDataItem & {
				#secretKey: "admin-password"
				#remoteRef: #config.externalSecrets.admin.passwordRemoteRef
			},
		]
	}
}

#DatabaseExternalSecret: {
	#config: #Config

	apiVersion: #config.externalSecrets.apiVersion
	kind:       "ExternalSecret"
	metadata: {
		name:      #config.#databaseSecretName
		namespace: #config.metadata.namespace
		labels:    #config.#labels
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
			name:           #config.#databaseSecretName
			creationPolicy: #config.externalSecrets.target.creationPolicy
		}
		data: [
			#ExternalSecretDataItem & {
				#secretKey: #config.database.external.existingSecretPasswordKey
				#remoteRef: #config.externalSecrets.database.passwordRemoteRef
			},
		]
	}
}

#BackupExternalSecret: {
	#config: #Config

	apiVersion: #config.externalSecrets.apiVersion
	kind:       "ExternalSecret"
	metadata: {
		name:      #config.#backupSecretName
		namespace: #config.metadata.namespace
		labels:    #config.#labels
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
			name:           #config.#backupSecretName
			creationPolicy: #config.externalSecrets.target.creationPolicy
		}
		data: [
			#ExternalSecretDataItem & {
				#secretKey: #config.backup.s3.existingSecretAccessKeyKey
				#remoteRef: #config.externalSecrets.backup.accessKeyRemoteRef
			},
			#ExternalSecretDataItem & {
				#secretKey: #config.backup.s3.existingSecretSecretKeyKey
				#remoteRef: #config.externalSecrets.backup.secretKeyRemoteRef
			},
		]
	}
}
