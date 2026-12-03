package templates

import (
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#TLSSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config._tlsSecretName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		annotations: {
			for k, v in #config.commonAnnotations if k != "action.timoni.sh/prune" {(k): v}
			timoniv1.Action.Keep
		}
	}
	type: "kubernetes.io/tls"
	stringData: {
		"tls.crt": #config.server.tls.crt
		"tls.key": #config.server.tls.key
		if #config.server.tls.caCrt != "" {
			"ca.crt": #config.server.tls.caCrt
		}
	}
}
