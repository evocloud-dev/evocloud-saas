package templates

import (
	"crypto/sha256"
	"encoding/hex"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#Secret: corev1.#Secret & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		annotations: {
			if #config.metadata.annotations != _|_ {
				for k, v in #config.metadata.annotations {(k): v}
			}
			for k, v in timoniv1.Action.Keep {(k): v}
			if #config.secret.value == "" {
				for k, v in timoniv1.Action.Oneoff {(k): v}
			}
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		if #config.secret.value != "" {
			secret_key: #config.secret.value
		}
		if #config.secret.value == "" {
			secret_key: hex.Encode(sha256.Sum256("xyops:\(#config.metadata.namespace):\(#config.metadata.name)"))
		}
	}
}
