// SPDX-License-Identifier: Apache-2.0

package templates

import (
	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#MemcachedHeadlessService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.#memcachedSubchartFullname)-headless"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "memcached"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type:                     "ClusterIP"
		clusterIP:                "None"
		publishNotReadyAddresses: true
		selector:                 #config.#memcachedSelectorLabels
		ports: [
			{
				name:       "memcache"
				port:       11211
				targetPort: "memcache"
				protocol:   "TCP"
			},
		]
	}
}

#MemcachedService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      #config.#memcachedSubchartFullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "memcached"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type:     "ClusterIP"
		selector: #config.#memcachedSelectorLabels
		ports: [
			{
				name:       "memcache"
				port:       11211
				targetPort: "memcache"
				protocol:   "TCP"
			},
		]
	}
}

#MemcachedStatefulSet: appsv1.#StatefulSet & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "StatefulSet"
	metadata: {
		name:      #config.#memcachedSubchartFullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "memcached"
		}
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	spec: appsv1.#StatefulSetSpec & {
		serviceName: "\(#config.#memcachedSubchartFullname)-headless"
		replicas:    #config.objectCache.memcached.replicaCount
		selector: matchLabels: #config.#memcachedSelectorLabels
		template: {
			metadata: {
				labels: #config.#memcachedSelectorLabels
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				securityContext: {
					fsGroup:             11211
					fsGroupChangePolicy: "OnRootMismatch"
					runAsGroup:          11211
					runAsNonRoot:        true
					runAsUser:           11211
				}
				terminationGracePeriodSeconds: 30
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				containers: [
					{
						name:            "memcached"
						image:           #config.objectCache.memcached.image.reference
						imagePullPolicy: #config.objectCache.memcached.image.pullPolicy
						args: [
							"-m",
							"\(#config.objectCache.memcached.memoryLimitMB)",
							"-p",
							"11211",
							"-U",
							"0",
							"-l",
							"0.0.0.0",
							"-c",
							"\(#config.objectCache.memcached.maxConnections)",
							"-t",
							"\(#config.objectCache.memcached.threads)",
							"-I",
							#config.objectCache.memcached.maxItemSize,
							"-B",
							"auto",
							"-X",
							"-o",
							"modern",
						]
						ports: [
							{
								name:          "memcache"
								containerPort: 11211
								protocol:      "TCP"
							},
						]
						livenessProbe: {
							tcpSocket: port: "memcache"
							initialDelaySeconds: 10
							periodSeconds:       10
						}
						readinessProbe: {
							tcpSocket: port: "memcache"
							initialDelaySeconds: 5
							periodSeconds:       10
						}
						securityContext: {
							allowPrivilegeEscalation: false
							capabilities: drop: ["ALL"]
							readOnlyRootFilesystem: true
						}
						if #config.objectCache.memcached.resources != _|_ {
							resources: #config.objectCache.memcached.resources
						}
						volumeMounts: [
							{
								name:      "tmp"
								mountPath: "/tmp"
							},
						]
					},
				]
				volumes: [
					{
						name:     "tmp"
						emptyDir: {}
					},
				]
			}
		}
	}
}
