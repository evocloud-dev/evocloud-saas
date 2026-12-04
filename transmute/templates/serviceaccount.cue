// SPDX-License-Identifier: Apache-2.0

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
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ || (#config.serviceAccount.annotations != _|_ && len(#config.serviceAccount.annotations) > 0) {
			annotations: {
				if #config.metadata.annotations != _|_ {
					#config.metadata.annotations
				}
				if #config.serviceAccount.annotations != _|_ && len(#config.serviceAccount.annotations) > 0 {
					#config.serviceAccount.annotations
				}
			}
		}
	}
	automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
}
