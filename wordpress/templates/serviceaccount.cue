// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ServiceAccount: corev1.#ServiceAccount & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      #config.#serviceAccountName
		namespace: #config.metadata.namespace
		labels:    #config.#labels
		if len(#config.#commonAnnotations) > 0 || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.serviceAccount.annotations[k] == _|_ {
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

#BackupServiceAccount: corev1.#ServiceAccount & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		name:      #config.#backupServiceAccountName
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "backup"
		}
		if len(#config.#commonAnnotations) > 0 || len(#config.backup.serviceAccount.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.backup.serviceAccount.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.backup.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	automountServiceAccountToken: #config.backup.serviceAccount.automountServiceAccountToken
}
