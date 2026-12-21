package templates

#TCPRoute: {
	#config: #Config

	apiVersion: "gateway.networking.k8s.io/v1alpha2"
	kind:       "TCPRoute"
	metadata: {
		name:      "\(#config.metadata.name)-ssh"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.tcpRoute.annotations) > 0 {
			annotations: #config.tcpRoute.annotations
		}
	}
	spec: {
		if len(#config.tcpRoute.parentRefs) > 0 {
			parentRefs: #config.tcpRoute.parentRefs
		}
		rules: [{
			backendRefs: [{
				kind: "Service"
				name: "\(#config.metadata.name)-ssh"
				port: #config.tcpRoute.port
			}]
		}]
	}
}
