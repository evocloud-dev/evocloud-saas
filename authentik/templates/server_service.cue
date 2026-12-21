package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ServerService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name: "\(#config.metadata.name)-\(#config.server.name)"
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": #config.server.name
			"app.kubernetes.io/part-of":   "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
			for k, v in #config.server.service.labels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.server.service.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.server.service.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.server.service.annotations {
					(k): v
				}
			}
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.server.service.type
		ports: [
			{
				name:       #config.server.service.servicePortHttpName
				protocol:   "TCP"
				port:       #config.server.service.servicePortHttp
				targetPort: #config.server.containerPorts.http
				if #config.server.service.type == "NodePort" {
					nodePort: #config.server.service.nodePortHttp
				}
				if #config.server.service.servicePortHttpAppProtocol != _|_ {
					appProtocol: #config.server.service.servicePortHttpAppProtocol
				}
			},
			{
				name:       #config.server.service.servicePortHttpsName
				protocol:   "TCP"
				port:       #config.server.service.servicePortHttps
				targetPort: #config.server.containerPorts.https
				if #config.server.service.type == "NodePort" {
					nodePort: #config.server.service.nodePortHttps
				}
				if #config.server.service.servicePortHttpsAppProtocol != _|_ {
					appProtocol: #config.server.service.servicePortHttpsAppProtocol
				}
			},
		]
		selector: #config.selector.labels & {
			"app.kubernetes.io/component": #config.server.name
		}
		if #config.server.service.type == "LoadBalancer" {
			if #config.server.service.loadBalancerIP != "" {
				loadBalancerIP: #config.server.service.loadBalancerIP
			}
			if len(#config.server.service.externalIPs) > 0 {
				externalIPs: #config.server.service.externalIPs
			}
			if len(#config.server.service.loadBalancerSourceRanges) > 0 {
				loadBalancerSourceRanges: #config.server.service.loadBalancerSourceRanges
			}
		}
		if #config.server.service.type == "ClusterIP" {
			if #config.server.service.clusterIP != "" {
				clusterIP: #config.server.service.clusterIP
			}
		}
		if #config.server.service.externalTrafficPolicy != "" {
			externalTrafficPolicy: #config.server.service.externalTrafficPolicy
		}
		if #config.server.service.sessionAffinity != "" {
			sessionAffinity: #config.server.service.sessionAffinity
		}
		if len(#config.server.service.sessionAffinityConfig) > 0 {
			sessionAffinityConfig: #config.server.service.sessionAffinityConfig
		}
		if #config.server.service.publishNotReadyAddresses != _|_ {
			publishNotReadyAddresses: #config.server.service.publishNotReadyAddresses
		}
	}
}
