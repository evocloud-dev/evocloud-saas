// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#SshService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.#fullname)-ssh"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.service.ssh.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.service.ssh.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.service.ssh.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.service.ssh.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		type: #config.service.ssh.type
		if #config.service.ssh.clusterIP != _|_ {
			clusterIP: #config.service.ssh.clusterIP
		}
		if #config.service.ssh.loadBalancerIP != _|_ {
			loadBalancerIP: #config.service.ssh.loadBalancerIP
		}
		if #config.service.ssh.externalTrafficPolicy != _|_ {
			externalTrafficPolicy: #config.service.ssh.externalTrafficPolicy
		}
		if len(#config.service.ssh.externalIPs) > 0 {
			externalIPs: #config.service.ssh.externalIPs
		}
		if len(#config.service.ssh.loadBalancerSourceRanges) > 0 {
			loadBalancerSourceRanges: #config.service.ssh.loadBalancerSourceRanges
		}
		if #config.service.ssh.loadBalancerClass != _|_ {
			loadBalancerClass: #config.service.ssh.loadBalancerClass
		}
		if #config.service.ssh.ipFamilyPolicy != _|_ {
			ipFamilyPolicy: #config.service.ssh.ipFamilyPolicy
		}
		if len(#config.service.ssh.ipFamilies) > 0 {
			ipFamilies: #config.service.ssh.ipFamilies
		}
		ports: [
			{
				port:       #config.service.ssh.port
				targetPort: "ssh"
				protocol:   "TCP"
				name:       "ssh"
				if #config.service.ssh.type == "NodePort" && #config.service.ssh.nodePort != "" {
					nodePort: #config.service.ssh.nodePort
				}
			},
		]
		selector: #config.selector.labels
	}
}
