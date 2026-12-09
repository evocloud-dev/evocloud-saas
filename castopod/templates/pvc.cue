package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#PersistentVolumeClaim: corev1.#PersistentVolumeClaim & {
	#config: #Config

	let _merged = #MergeAnnotations & {
		if #config.metadata.annotations != _|_ {
			#common: #config.metadata.annotations
		}
		if #config.persistence.annotations != _|_ {
			#specific: #config.persistence.annotations
		}
	}

	apiVersion: "v1"
	kind:       "PersistentVolumeClaim"
	metadata: {
		name:      "\(#config.metadata.name)-data"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if _merged.#hasAnnotations {
			annotations: _merged.annotations
		}
	}
	spec: corev1.#PersistentVolumeClaimSpec & {
		accessModes: [#config.persistence.accessMode]
		if #config.persistence.storageClass != "" {
			storageClassName: #config.persistence.storageClass
		}
		resources: {
			requests: {
				storage: #config.persistence.size
			}
		}
	}
}
