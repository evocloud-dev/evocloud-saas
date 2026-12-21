// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#PVC: corev1.#PersistentVolumeClaim & {
	#config: #Config

	apiVersion: "v1"
	kind:       "PersistentVolumeClaim"
	metadata: {
		name:      "\(#config.#fullname)-data"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.persistence.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.persistence.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.persistence.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		accessModes: [#config.persistence.accessMode]
		if #config.persistence.storageClass != "" {
			storageClassName: #config.persistence.storageClass
		}
		resources: requests: storage: #config.persistence.size
	}
}
