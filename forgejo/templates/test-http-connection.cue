package templates

import (
	"encoding/yaml"
	"uuid"

	batchv1 "k8s.io/api/batch/v1"
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#TestJob: batchv1.#Job & {
	#config: #Config

	apiVersion: "batch/v1"
	kind:       "Job"
	metadata: {
		name:        "\(#config.metadata.name)-test-connection"
		namespace:   #config.metadata.namespace
		labels:      #config.metadata.labels
		annotations: timoniv1.Action.Force
	}
	spec: batchv1.#JobSpec & {
		template: corev1.#PodTemplateSpec & {
			metadata: annotations: "timoni.sh/checksum": "\(uuid.SHA1(uuid.ns.DNS, yaml.Marshal(#config)))"
			spec: {
				containers: [{
					name:  "wget"
					image: "\(#config.test.image.name):\(#config.test.image.tag)"
					command: ["sh", "-c"]
					args: ["""
						for i in $(seq 1 20); do
						  wget -T 5 -O /dev/null '\(#config.metadata.name)-http:\(#config.service.http.port)' && exit 0
						  sleep 3
						done
						exit 1
						"""]
				}]
				restartPolicy: "Never"
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
			}
		}
		backoffLimit: 1
	}
}
