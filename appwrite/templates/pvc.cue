package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#PVC: corev1.#PersistentVolumeClaim & {
	#config:     #Config
	#volumeName: string
	#size:       string

	apiVersion: "v1"
	kind:       "PersistentVolumeClaim"
	metadata: {
		name:      "\(#config._fullname)-\(#volumeName)"
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	spec: corev1.#PersistentVolumeClaimSpec & {
		accessModes: #config.persistence.accessModes
		if #config.persistence.storageClass != "" {
			storageClassName: #config.persistence.storageClass
		}
		resources: {
			requests: {
				storage: #size
			}
		}
	}
}
