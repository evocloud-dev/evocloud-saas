@extern(embed)

package templates

import (
	"strings"

	corev1 "k8s.io/api/core/v1"
)

#InlineConfigSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-inline-config"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
	}
	type: "Opaque"
	stringData: {
		let _top = {APP_NAME: true, RUN_USER: true, RUN_MODE: true, APP_SLOGAN: true, APP_DISPLAY_NAME_FORMAT: true}
		"_generals_": strings.Join([for k, v in #config.gitea.config if _top[k] != _|_ {"\(k)=\(v)"}], "\n")
		for section, sectionMap in #config.gitea.config if _top[section] == _|_ {
			let _lines = [for k, v in sectionMap {"\(k)=\(v)"}]
			if len(_lines) > 0 {
				"\(section)": strings.Join(_lines, "\n")
			}
		}
	}
}

#ConfigSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config.metadata.name
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
	}
	type: "Opaque"
	stringData: {
		"config_environment.sh": string @embed(file="config_environment.sh", type=text)
	}
}
