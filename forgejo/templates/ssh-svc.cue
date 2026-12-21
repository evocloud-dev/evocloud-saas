package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#SSHService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.metadata.name)-ssh"
		namespace: #config.metadata.namespace
		labels: {
			#config.metadata.labels
			"app.kubernetes.io/component": "ssh"
			#config.service.ssh.labels
		}
		if len(#config.service.ssh.annotations) > 0 {
			annotations: #config.service.ssh.annotations
		}
	}
	spec: corev1.#ServiceSpec & {
		type: #config.service.ssh.type
		if #config.service.ssh.type == "LoadBalancer" {
			if #config.service.ssh.loadBalancerClass != "" {
				loadBalancerClass: #config.service.ssh.loadBalancerClass
			}
			if #config.service.ssh.loadBalancerIP != "" {
				loadBalancerIP: #config.service.ssh.loadBalancerIP
			}
			if len(#config.service.ssh.loadBalancerSourceRanges) > 0 {
				loadBalancerSourceRanges: #config.service.ssh.loadBalancerSourceRanges
			}
		}
		if #config.service.ssh.clusterIP != "" && #config.service.ssh.type == "ClusterIP" {
			clusterIP: #config.service.ssh.clusterIP
		}
		if len(#config.service.ssh.externalIPs) > 0 {
			externalIPs: #config.service.ssh.externalIPs
		}
		if #config.service.ssh.ipFamilyPolicy != "" {
			ipFamilyPolicy: #config.service.ssh.ipFamilyPolicy
		}
		if len(#config.service.ssh.ipFamilies) > 0 {
			ipFamilies: #config.service.ssh.ipFamilies
		}
		if #config.service.ssh.externalTrafficPolicy != "" {
			externalTrafficPolicy: #config.service.ssh.externalTrafficPolicy
		}
		ports: [
			{
				name:       "ssh"
				port:       #config.service.ssh.port
				targetPort: "ssh"
				protocol:   "TCP"
				if #config.service.ssh.nodePort != 0 {
					nodePort: #config.service.ssh.nodePort
				}
			},
		]
		selector: #config.selector.labels
	}
}
