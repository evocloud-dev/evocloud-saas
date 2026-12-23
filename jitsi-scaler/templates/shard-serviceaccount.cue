package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ShardServiceAccount: corev1.#ServiceAccount & {
	#config:    #Config
	#shardName: string

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/part-of": #shardName
		}
		if len(#config.serviceAccount.annotations) > 0 {
			annotations: #config.serviceAccount.annotations
		}
	}
}
