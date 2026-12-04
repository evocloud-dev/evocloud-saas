// SPDX-License-Identifier: Apache-2.0
@extern(embed)

package templates

import (
	timoniv1 "timoni.sh/core/v1alpha1"
)

_bootstrapScript: string @embed(file="bootstrap.mjs", type=text)

#BootstrapConfigMap: timoniv1.#ImmutableConfig & {
	#config: #Config
	#Kind:   timoniv1.#ConfigMapKind
	#Meta: {
		name:      #config.#bootstrapConfigMapName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	#Data: {
		"bootstrap.mjs": _bootstrapScript
	}
}
