package templates

#Route: {
	#config: #Config

	apiVersion: "route.openshift.io/v1"
	kind:       "Route"
	metadata: {
		name:      "\(#config.metadata.name)-http"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.route.annotations) > 0 {
			annotations: #config.route.annotations
		}
	}
	spec: {
		if #config.route.host != "" {
			host: #config.route.host
		}
		if #config.route.wildcardPolicy != _|_ {
			wildcardPolicy: #config.route.wildcardPolicy
		}
		to: {
			kind:   "Service"
			name:   "\(#config.metadata.name)-http"
			weight: 100
		}
		port: {
			targetPort: "http"
		}
		tls: {
			termination:                   #config.route.tls.termination
			insecureEdgeTerminationPolicy: #config.route.tls.insecureEdgeTerminationPolicy
			if #config.route.tls.existingSecret != "" {
				externalCertificate: #config.route.tls.existingSecret
			}
			if #config.route.tls.existingSecret == "" &&
				#config.route.tls.certificate != "" && #config.route.tls.privateKey != "" && #config.route.tls.caCertificate != "" {
				certificate:   #config.route.tls.certificate
				key:           #config.route.tls.privateKey
				caCertificate: #config.route.tls.caCertificate
			}
		}
	}
}
