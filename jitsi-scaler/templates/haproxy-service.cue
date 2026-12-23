package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#HAProxyService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-haproxy"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "haproxy"
		}
		if len(#config.haproxy.service.annotations) > 0 {
			annotations: #config.haproxy.service.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.haproxy.service.type
		ports: [
			{
				name:       "http"
				port:       #config.haproxy.service.port
				protocol:   "TCP"
				targetPort: "http"
			},
		]
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "haproxy"
		}
	}
}

#HAProxyPeersService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-haproxy-peers"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "haproxy"
		}
	}
	spec: corev1.#ServiceSpec & {
		clusterIP:                "None"
		publishNotReadyAddresses: true
		ports: [
			{
				name:       "peers"
				port:       #config.haproxy.servicePeers.port
				protocol:   "TCP"
				targetPort: "peers"
			},
		]
		selector: {
			"app.kubernetes.io/name":      #config.metadata.name
			"app.kubernetes.io/component": "haproxy"
		}
	}
}
