// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#CloudNativePGSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.#fullname)-cloudnativepg"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.cloudnativePG.credentials.new.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.cloudnativePG.credentials.new.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.cloudnativePG.credentials.new.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.cloudnativePG.credentials.new.annotations {
					(k): v
				}
			}
		}
	}
	type: "kubernetes.io/basic-auth"
	stringData: {
		username: #config.cloudnativePG.credentials.username
		password: #config.cloudnativePG.credentials.new.password
	}
}

#CloudNativePGCluster: {
	#config: #Config

	apiVersion: "postgresql.cnpg.io/v1"
	kind:       "Cluster"
	metadata: {
		name:      "\(#config.#fullname)-cloudnativepg"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.cloudnativePG.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.cloudnativePG.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.cloudnativePG.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.cloudnativePG.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		if #config.cloudnativePG.affinity != _|_ {
			affinity: #config.cloudnativePG.affinity
		}
		bootstrap: initdb: {
			database: #config.cloudnativePG.credentials.database
			owner:    #config.cloudnativePG.credentials.username
			secret: name: #config.#cloudnativePGSecretName
		}
		imageName: "\(#config.cloudnativePG.image.registry)/\(#config.cloudnativePG.image.repository):\(#config.cloudnativePG.image.tag)"
		instances: #config.cloudnativePG.instances
		monitoring: enablePodMonitor: #config.cloudnativePG.monitoring.enablePodMonitor
		postgresql: parameters:       #config.cloudnativePG.postgresql.parameters
		priorityClassName: #config.cloudnativePG.priorityClassName
		if #config.cloudnativePG.resources != _|_ {
			resources: #config.cloudnativePG.resources
		}
		storage: {
			size: #config.cloudnativePG.storage.size
			if #config.cloudnativePG.storage.storageClass != "" {
				storageClass: #config.cloudnativePG.storage.storageClass
			}
		}
		if len(#config.cloudnativePG.topologySpreadConstraints) > 0 {
			topologySpreadConstraints: #config.cloudnativePG.topologySpreadConstraints
		}
		if #config.cloudnativePG.walStorage.enabled {
			walStorage: {
				size: #config.cloudnativePG.walStorage.size
				if #config.cloudnativePG.walStorage.storageClass != "" {
					storageClass: #config.cloudnativePG.walStorage.storageClass
				}
			}
		}
	}
}
