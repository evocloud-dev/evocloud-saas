@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example: 'cue cmd -t debug -t name=forgejo -t namespace=forgejo -t mv=1.0.0 -t kv=1.30.0 build'.
values: {
	replicaCount: 1
	image: {
		registry:   "code.forgejo.org"
		repository: "forgejo/forgejo"
		tag:        "15.0.12"
		digest:     ""
		rootless:   true
	}
	httpRoute: {
		enabled: true
		parentRefs: [{
			name:      "contour"
			namespace: "projectcontour"
		}]
		hostnames: ["git.example.com"]
	}
	test: {
		enabled: true
		image: {
			name: "busybox"
			tag:  "latest"
		}
	}
}
