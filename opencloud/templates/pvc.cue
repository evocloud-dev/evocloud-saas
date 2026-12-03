package templates

import (
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#PVC: corev1.#PersistentVolumeClaim & {
	#config: #Config

	apiVersion: "v1"
	kind:       "PersistentVolumeClaim"
	metadata: {
		name:      #config._claimName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.persistence.retain || len(#config.commonAnnotations) > 0 || len(#config.persistence.annotations) > 0 {
			annotations: {
				for k, v in #config.commonAnnotations if #config.persistence.annotations[k] == _|_ && (!#config.persistence.retain || k != "action.timoni.sh/prune") {(k): v}
				for k, v in #config.persistence.annotations if !#config.persistence.retain || k != "action.timoni.sh/prune" {(k): v}
				if #config.persistence.retain {
					timoniv1.Action.Keep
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
		resources: requests: storage: #config.persistence.size
	}
}
