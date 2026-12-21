package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#Storage: {
	#config: #Config

	booksPvc: corev1.#PersistentVolumeClaim & {
		apiVersion: "v1"
		kind:       "PersistentVolumeClaim"
		metadata: {
			name:      "\(#config.metadata.name)-books-pvc"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "books"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: corev1.#PersistentVolumeClaimSpec & {
			accessModes: #config.storage.books.accessModes
			resources: requests: storage: #config.storage.books.size
			if #config.storage.books.storageClassName != "" {
				storageClassName: #config.storage.books.storageClassName
			}
		}
	}

	dataPvc: corev1.#PersistentVolumeClaim & {
		apiVersion: "v1"
		kind:       "PersistentVolumeClaim"
		metadata: {
			name:      "\(#config.metadata.name)-data-pvc"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "data"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		spec: corev1.#PersistentVolumeClaimSpec & {
			accessModes: #config.storage.data.accessModes
			resources: requests: storage: #config.storage.data.size
			if #config.storage.data.storageClassName != "" {
				storageClassName: #config.storage.data.storageClassName
			}
		}
	}
}
