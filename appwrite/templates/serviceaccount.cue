package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ServiceAccount: corev1.#ServiceAccount & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      #config._serviceAccountName
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				for k, v in #config._baseAnnotations if #config.serviceAccount.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
}
