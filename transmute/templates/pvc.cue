// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#PersistentVolumeClaim: corev1.#PersistentVolumeClaim & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "PersistentVolumeClaim"
	metadata: {
		name:      #config._claimName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ || (#config.persistence.annotations != _|_ && len(#config.persistence.annotations) > 0) {
			annotations: {
				if #config.metadata.annotations != _|_ {
					#config.metadata.annotations
				}
				if #config.persistence.annotations != _|_ && len(#config.persistence.annotations) > 0 {
					#config.persistence.annotations
				}
			}
		}
	}
	spec: corev1.#PersistentVolumeClaimSpec & {
		accessModes: #config.persistence.accessModes
		if #config.persistence.storageClass == "-" {
			storageClassName: ""
		}
		if #config.persistence.storageClass != "" && #config.persistence.storageClass != "-" {
			storageClassName: #config.persistence.storageClass
		}
		resources: {
			requests: {
				storage: #config.persistence.size
			}
		}
	}
}
