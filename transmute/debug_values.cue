// SPDX-License-Identifier: Apache-2.0

@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example: 'cue cmd -t debug -t name=transmute -t namespace=transmute -t mv=2.0.1 -t kv=1.31.0 build'.
values: {
	podAnnotations: "cluster-autoscaler.kubernetes.io/safe-to-evict": "true"
	image: {
		repository: "ghcr.io/transmute-app/transmute"
		tag:        "v2.1.1"
		digest:     ""
	}
	config: {
		appUrl: "https://transmute.example.com"
	}
}
