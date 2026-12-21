// SPDX-License-Identifier: Apache-2.0
@if(debug)

package main

// Values used by debug_tool.cue and `timoni mod vet --debug`.
// Debug example 'cue cmd -t debug -t name=test -t namespace=test -t mv=1.2.1 -t kv=1.28.0 build'.
values: {
	commonAnnotations: "example.com/environment":                     "debug"
	podAnnotations: "cluster-autoscaler.kubernetes.io/safe-to-evict": "false"

	xyops: {
		baseUrl:       "https://xyops.example.com"
		emailFrom:     "xyops@example.com"
		smtpHost:      "smtp.example.com"
		smtpPort:      587
		httpsEnabled:  false
		xysatLocal:    true
		timezone:      "UTC"
		nodeMaxMemory: 768
		extraEnv: [
			{
				name:  "XYOPS_client__name"
				value: "Acme Ops"
			},
			{
				name:  "XYOPS_mail_settings__secure"
				value: "false"
			},
		]
	}

	serviceAccount: {
		create: true
		annotations: "example.com/sa": "xyops"
	}

	httpRoute: {
		enabled: true
		hostnames: ["xyops.example.com"]
		parentRefs: [
			{
				name:      "shared-gtw"
				namespace: "evocloud-ns"
			},
		]
	}

	securityProfile: {
		enabled: true
	}

	resources: {
		requests: {
			cpu:    "250m"
			memory: "512Mi"
		}
		limits: {
			cpu:    "1000m"
			memory: "1Gi"
		}
	}

	affinity: nodeAffinity: requiredDuringSchedulingIgnoredDuringExecution: nodeSelectorTerms: [{
		matchExpressions: [{
			key:      "kubernetes.io/os"
			operator: "In"
			values: ["linux"]
		}]
	}]
}
