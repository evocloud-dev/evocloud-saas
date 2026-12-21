package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#PersistentVolumeClaim: corev1.#PersistentVolumeClaim & {
	#config: #Config

	apiVersion: "v1"
	kind:       "PersistentVolumeClaim"
	metadata: {
		name:      #config.persistence.claimName
		namespace: #config.metadata.namespace
		if len(#config.persistence.annotations) > 0 {
			annotations: #config.persistence.annotations
		}
		if len(#config.persistence.labels) > 0 {
			labels: #config.persistence.labels
		}
	}
	spec: corev1.#PersistentVolumeClaimSpec & {
		if #config.replicaCount > 1 {
			accessModes: ["ReadWriteMany"]
		}
		if #config.replicaCount <= 1 {
			accessModes: #config.persistence.accessModes
		}
		volumeMode: "Filesystem"
		if #config.persistence.storageClass != "" {
			storageClassName: #config.persistence.storageClass
		}
		if #config.persistence.volumeName != "" {
			volumeName: #config.persistence.volumeName
		}
		resources: {
			requests: {
				storage: #config.persistence.size
			}
		}
	}
}
