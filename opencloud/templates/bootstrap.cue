@extern(embed)

package templates

import (
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

_bootstrapScript: string @embed(file="bootstrap.sh", type=text)

#BootstrapConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      #config._bootstrapConfigMapName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	data: {
		"bootstrap.sh": _bootstrapScript
	}
}

#BootstrapSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config._bootstrapSecretName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		annotations: {
			for k, v in #config.commonAnnotations if k != "action.timoni.sh/prune" && k != "action.timoni.sh/one-off" {(k): v}
			timoniv1.Action.Keep
			timoniv1.Action.Oneoff
		}
	}
	type: "Opaque"
	stringData: {
		(#config.bootstrap.passwordKey): #config.bootstrap.password
	}
}
