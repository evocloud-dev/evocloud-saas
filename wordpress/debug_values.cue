// SPDX-License-Identifier: Apache-2.0

@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example:
// cue cmd -t debug -t name=wordpress -t namespace=default -t mv=3.3.3 -t kv=1.30.0 build
values: {
	replicaCount: 1
	podAnnotations: "cluster-autoscaler.kubernetes.io/safe-to-evict": "true"
	wordpress: {
		siteUrl:          "https://blog.example.com"
		siteTitle:        "WordPress Debug"
		adminUser:        "admin"
		adminEmail:       "admin@example.com"
		tablePrefix:      "wp_"
		disallowFileEdit: true
	}
	php: ini: """
		upload_max_filesize = 64M
		post_max_size = 64M
		memory_limit = 256M
		"""
	serviceAccount: create: true
	metrics: {
		enabled: true
		serviceMonitor: enabled: true
	}
	pdb: enabled:             true
	wpCron: cronJob: enabled: true
	bootstrap: enabled:       true
}
