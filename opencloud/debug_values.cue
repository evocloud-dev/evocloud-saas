// SPDX-License-Identifier: Apache-2.0

@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example 'cue cmd -t debug -t name=opencloud -t namespace=files -t mv=1.0.4 -t kv=1.30.0 build'.
values: {
	server: {
		publicUrl: "https://files.example.com"
		tls: existingSecret: "opencloud-server-tls"
		backendTLS: caCertificateRefs: [{
			group: ""
			kind:  "ConfigMap"
			name:  "opencloud-backend-ca"
		}]
	}
	bootstrap: existingSecret: "opencloud-initial-admin"
	persistence: size:         "100Gi"
	metrics: {
		enabled:        true
		existingSecret: "opencloud-prometheus-token"
		serviceMonitor: {
			enabled: true
			labels: release: "monitoring"
		}
		prometheusRule: {
			enabled: true
			labels: release: "monitoring"
		}
	}
	gatewayAPI: {
		enabled: true
		httpRoutes: [{
			parentRefs: [{
				name:        "shared"
				namespace:   "gateway-system"
				sectionName: "https"
			}]
			hostnames: ["files.example.com"]
		}]
	}
}
