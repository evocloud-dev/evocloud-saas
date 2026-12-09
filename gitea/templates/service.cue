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
		labels:    #config.metadata.labels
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
			},
		]
		selector: #config.selector.labels
	}
}

#SshService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      "\(#config.#fullname)-ssh"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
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
