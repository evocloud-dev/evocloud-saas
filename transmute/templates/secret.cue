// SPDX-License-Identifier: Apache-2.0

package templates

import (
	"crypto/sha256"
	"encoding/hex"

	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#Secret: corev1.#Secret & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config._secretName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ || #config.auth.secretKey == "" {
			annotations: {
				if #config.metadata.annotations != _|_ {
					#config.metadata.annotations
				}
				if #config.auth.secretKey == "" {
					timoniv1.Action.Oneoff
				}
			}
		}
	}
	type: "Opaque"
	let _derivedKey = hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.metadata.name)/auth-secret-key"))
	let _secretKey = {
		if #config.auth.secretKey != "" {
			#config.auth.secretKey
		}
		if #config.auth.secretKey == "" {
			_derivedKey
		}
	}
	stringData: {
		(#config.auth.secretKeyKey): _secretKey
		if #config.oidc.enabled && #config.oidc.clientSecret != "" {
			(#config.oidc.clientSecretKey): #config.oidc.clientSecret
		}
	}
}
