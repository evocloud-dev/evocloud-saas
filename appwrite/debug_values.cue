@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example 'cue cmd -t debug -t name=appwrite -t namespace=appwrite -t mv=2.7.4 -t kv=1.30.0 build'.
values: {
	image: {
		repository: "docker.io/appwrite/appwrite"
		tag:        "2.7.4"
		digest:     ""
	}
	console: image: {
		repository: "docker.io/appwrite/new"
		tag:        "1.2.181-self-hosted"
		digest:     ""
	}
	initImage: {
		repository: "docker.io/library/busybox"
		tag:        "1.37"
		digest:     ""
	}
	mariadb: image: {
		repository: "docker.io/library/mariadb"
		tag:        "13.0.2"
		digest:     ""
	}
	redis: image: {
		repository: "docker.io/library/redis"
		tag:        "8.10.3"
		digest:     ""
	}
	gateway: {
		enabled:   true
		hostnames: ["appwrite.example.com"]
		parentRefs: [{
			name:      "shared-gtw"
			namespace: "evocloud-ns"
		}]
	}
}
