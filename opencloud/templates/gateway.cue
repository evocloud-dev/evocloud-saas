package templates

import (
	corev1 "k8s.io/api/core/v1"
)

// #HTTPRoute mirrors templates/gateway-httproute.yaml.
#HTTPRoute: {
	#config: #Config
	#route:  #config.#GatewayHTTPRouteItem
	#index:  int

	_name: [
		if #route.name != "" {#route.name},
		if #index > 0 {"\(#config._fullname)-\(#index)"},
		#config._fullname,
	][0]

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "HTTPRoute"
	metadata: {
		name:      _name
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.metadata.labels if #route.labels[k] == _|_ {(k): v}
			#route.labels
		}
		if len(#config.commonAnnotations) > 0 || len(#route.annotations) > 0 {
			annotations: {
				for k, v in #config.commonAnnotations if #route.annotations[k] == _|_ {(k): v}
				#route.annotations
			}
		}
	}
	spec: {
		parentRefs: #route.parentRefs
		if len(#route.hostnames) > 0 {
			hostnames: #route.hostnames
		}
		rules: [
			if len(#route.rules) > 0 {
				for r in #route.rules {
					{
						if len(r.matches) > 0 {
							matches: r.matches
						}
						if len(r.filters) > 0 {
							filters: r.filters
						}
						if len(r.backendRefs) > 0 {
							backendRefs: r.backendRefs
						}
						if len(r.backendRefs) == 0 && !r.omitDefaultBackend {
							backendRefs: [
								{
									name: #config._fullname
									port: #config.service.port
								},
							]
						}
					}
				}
			},
			if len(#route.rules) == 0 {
				{
					backendRefs: [
						{
							name: #config._fullname
							port: #config.service.port
						},
					]
				}
			},
		]
	}
}

#BackendCAConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      #config._backendCAConfigMapName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	data: {
		"ca.crt": #config.server.tls.caCrt
	}
}

#BackendTLSPolicy: {
	#config: #Config

	_hasGeneratedCA: #config.server.tls.existingSecret == "" && #config.server.tls.caCrt != ""

	apiVersion: "gateway.networking.k8s.io/v1"
	kind:       "BackendTLSPolicy"
	metadata: {
		name:      #config._fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	spec: {
		targetRefs: [
			{
				group:       ""
				kind:        "Service"
				name:        #config._fullname
				sectionName: "http"
			},
		]
		validation: {
			hostname: #config._backendTLSHostname
			if _hasGeneratedCA {
				caCertificateRefs: [
					{
						group: ""
						kind:  "ConfigMap"
						name:  #config._backendCAConfigMapName
					},
				]
			}
			if !_hasGeneratedCA && #config.server.backendTLS.useSystemCAs {
				wellKnownCACertificates: "System"
			}
			if !_hasGeneratedCA && !#config.server.backendTLS.useSystemCAs && len(#config.server.backendTLS.caCertificateRefs) > 0 {
				caCertificateRefs: #config.server.backendTLS.caCertificateRefs
			}
		}
	}
}
