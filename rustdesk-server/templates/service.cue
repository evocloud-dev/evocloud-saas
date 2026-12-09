package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#Service: corev1.#Service & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      #config._fullname
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if #config.metadata.annotations != _|_ || len(#config.service.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations {
						(k): v
					}
				}
				for k, v in #config.service.annotations {
					(k): v
				}
			}
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.service.type
		if #config.service.type != "ClusterIP" {
			externalTrafficPolicy: #config.service.externalTrafficPolicy
		}
		if #config.service.ipFamilyPolicy != "" {
			ipFamilyPolicy: #config.service.ipFamilyPolicy
		}
		if len(#config.service.ipFamilies) > 0 {
			ipFamilies: #config.service.ipFamilies
		}
		if #config.service.type == "LoadBalancer" {
			if #config.service.loadBalancerClass != "" {
				loadBalancerClass: #config.service.loadBalancerClass
			}
			if len(#config.service.loadBalancerSourceRanges) > 0 {
				loadBalancerSourceRanges: #config.service.loadBalancerSourceRanges
			}
		}
		selector: #config._selectorLabels
		ports: [
			{
				name:       "nat"
				port:       #config.server.rendezvousPort - 1
				targetPort: #config.server.rendezvousPort - 1
				protocol:   "TCP"
				if #config.service.type != "ClusterIP" && #config.service.nodePorts.nat > 0 {
					nodePort: #config.service.nodePorts.nat
				}
			},
			{
				name:       "rendezvous"
				port:       #config.server.rendezvousPort
				targetPort: #config.server.rendezvousPort
				protocol:   "TCP"
				if #config.service.type != "ClusterIP" && #config.service.nodePorts.rendezvous > 0 {
					nodePort: #config.service.nodePorts.rendezvous
				}
			},
			{
				name:       "rendezvous-udp"
				port:       #config.server.rendezvousPort
				targetPort: #config.server.rendezvousPort
				protocol:   "UDP"
				if #config.service.type != "ClusterIP" && #config.service.nodePorts.rendezvousUdp > 0 {
					nodePort: #config.service.nodePorts.rendezvousUdp
				}
			},
			{
				name:       "relay"
				port:       #config.server.relayPort
				targetPort: "relay"
				protocol:   "TCP"
				if #config.service.type != "ClusterIP" && #config.service.nodePorts.relay > 0 {
					nodePort: #config.service.nodePorts.relay
				}
			},
			if #config.websocket.enabled {
				{
					name:       "rendezvous-ws"
					port:       #config.server.rendezvousPort + 2
					targetPort: #config.server.rendezvousPort + 2
					protocol:   "TCP"
					if #config.service.type != "ClusterIP" && #config.service.nodePorts.rendezvousWs > 0 {
						nodePort: #config.service.nodePorts.rendezvousWs
					}
				}
			},
			if #config.websocket.enabled {
				{
					name:       "relay-ws"
					port:       #config.server.relayPort + 2
					targetPort: #config.server.relayPort + 2
					protocol:   "TCP"
					if #config.service.type != "ClusterIP" && #config.service.nodePorts.relayWs > 0 {
						nodePort: #config.service.nodePorts.relayWs
					}
				}
			},
		]
	}
}
