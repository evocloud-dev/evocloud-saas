package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#AdminSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-admin"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
	}
	type: "Opaque"
	stringData: {
		username: #config.gitea.admin.username
		password: #config.gitea.admin.password
	}
}
