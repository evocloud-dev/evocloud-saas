package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ServiceAccount: corev1.#ServiceAccount & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      #config._serviceAccountName
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if #config.metadata.annotations != _|_ || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations {
						(k): v
					}
				}
				for k, v in #config.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
}
