package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#HTTPService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-http"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "http"
			#config.service.http.labels
		}
		if len(#config.service.http.annotations) > 0 {
			annotations: #config.service.http.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.service.http.type
		if #config.service.http.type == "LoadBalancer" {
			if #config.service.http.loadBalancerClass != "" {
				loadBalancerClass: #config.service.http.loadBalancerClass
			}
			if #config.service.http.loadBalancerIP != "" {
				loadBalancerIP: #config.service.http.loadBalancerIP
			}
			if len(#config.service.http.loadBalancerSourceRanges) > 0 {
				loadBalancerSourceRanges: #config.service.http.loadBalancerSourceRanges
			}
		}
		if len(#config.service.http.externalIPs) > 0 {
			externalIPs: #config.service.http.externalIPs
		}
		if #config.service.http.ipFamilyPolicy != "" {
			ipFamilyPolicy: #config.service.http.ipFamilyPolicy
		}
		if len(#config.service.http.ipFamilies) > 0 {
			ipFamilies: #config.service.http.ipFamilies
		}
		if #config.service.http.externalTrafficPolicy != "" {
			externalTrafficPolicy: #config.service.http.externalTrafficPolicy
		}
		if #config.service.http.clusterIP != "" && #config.service.http.type == "ClusterIP" {
			clusterIP: #config.service.http.clusterIP
		}
		ports: [
			{
				name:       "http"
				port:       #config.service.http.port
				targetPort: "http"
				if #config.service.http.nodePort != 0 {
					nodePort: #config.service.http.nodePort
				}
			},
			for p in #config.service.http.extraPorts {p},
		]
		selector: #config.selector.labels
	}
}
