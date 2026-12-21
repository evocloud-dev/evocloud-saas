// SPDX-License-Identifier: Apache-2.0

package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#HttpService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.#fullname)-http"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & #config.service.http.labels
		if len(#config.#commonAnnotations) > 0 || len(#config.service.http.annotations) > 0 {
			annotations: {
				for k, v in #config.#commonAnnotations if #config.service.http.annotations[k] == _|_ {
					(k): v
				}
				for k, v in #config.service.http.annotations {
					(k): v
				}
			}
		}
	}
	spec: {
		type: #config.service.http.type
		if #config.service.http.clusterIP != _|_ {
			clusterIP: #config.service.http.clusterIP
		}
		if #config.service.http.loadBalancerIP != _|_ {
			loadBalancerIP: #config.service.http.loadBalancerIP
		}
		if #config.service.http.externalTrafficPolicy != _|_ {
			externalTrafficPolicy: #config.service.http.externalTrafficPolicy
		}
		if len(#config.service.http.externalIPs) > 0 {
			externalIPs: #config.service.http.externalIPs
		}
		if len(#config.service.http.loadBalancerSourceRanges) > 0 {
			loadBalancerSourceRanges: #config.service.http.loadBalancerSourceRanges
		}
		if #config.service.http.loadBalancerClass != _|_ {
			loadBalancerClass: #config.service.http.loadBalancerClass
		}
		if #config.service.http.ipFamilyPolicy != _|_ {
			ipFamilyPolicy: #config.service.http.ipFamilyPolicy
		}
		if len(#config.service.http.ipFamilies) > 0 {
			ipFamilies: #config.service.http.ipFamilies
		}
		ports: [
			{
				port:       #config.service.http.port
				targetPort: "http"
				protocol:   "TCP"
				name:       "http"
				if #config.service.http.type == "NodePort" && #config.service.http.nodePort != "" {
					nodePort: #config.service.http.nodePort
				}
			},
		]
		selector: #config.selector.labels
	}
}
