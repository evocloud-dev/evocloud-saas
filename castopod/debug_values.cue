@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example: 'cue cmd -t debug -t name=castopod -t namespace=castopod -t mv=1.2.17 -t kv=1.30.0 build'.
values: {
	podAnnotations: "cluster-autoscaler.kubernetes.io/safe-to-evict": "true"
	castopod: {
		baseURL: "https://podcast.example.com"
		admin: {
			create:   true
			username: "admin"
			email:    "admin@example.com"
			password: "debug-password-123"
		}
	}
	ingress: {
		enabled:          true
		ingressClassName: "nginx"
		hosts: [{
			host: "podcast.example.com"
		}]
		tls: [{
			hosts: ["podcast.example.com"]
			secretName: "castopod-tls"
		}]
	}
}
