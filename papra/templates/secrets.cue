// SPDX-License-Identifier: Apache-2.0
package templates

import (
	"crypto/sha256"
	"encoding/hex"
	"strings"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#AuthSecret: corev1.#Secret & {
	#config: #Config

	let _value = [
		if #config.auth.secret != "" { #config.auth.secret },
		hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.#fullname)/auth")),
	][0]

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config.#authSecretName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.auth.secret == "" || #config.metadata.annotations != _|_ {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations { "\(k)": v }
				}
				if #config.auth.secret == "" {
					timoniv1.Action.Oneoff
				}
			}
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		"\(#config.auth.secretKey)": _value
	}
}

#BootstrapSecret: corev1.#Secret & {
	#config: #Config

	let _value = [
		if #config.bootstrap.password != "" { #config.bootstrap.password },
		strings.SliceRunes(hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.#fullname)/bootstrap")), 0, 32),
	][0]

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config.#bootstrapSecretName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.bootstrap.password == "" || #config.metadata.annotations != _|_ {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations { "\(k)": v }
				}
				if #config.bootstrap.password == "" {
					timoniv1.Action.Oneoff
				}
			}
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		"\(#config.bootstrap.passwordKey)": _value
	}
}
