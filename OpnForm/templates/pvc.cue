package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#StoragePVC: corev1.#PersistentVolumeClaim & {
	#config: #Config

	apiVersion: "v1"
	kind:       "PersistentVolumeClaim"
	metadata:   #config.components.storage
	spec: corev1.#PersistentVolumeClaimSpec & {
		accessModes: [
			#config.objectStorage.persistence.accessMode,
		]
		resources: requests: storage: #config.objectStorage.persistence.size
		if #config.objectStorage.persistence.storageClassName != "" {
			storageClassName: #config.objectStorage.persistence.storageClassName
		}
	}
}
