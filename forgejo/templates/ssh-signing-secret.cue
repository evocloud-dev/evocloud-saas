package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#SSHSigningSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-ssh-signing-key"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
	}
	type: "Opaque"
	stringData: {
		privateKey: #config.signing.ssh.privateKey
	}
}
