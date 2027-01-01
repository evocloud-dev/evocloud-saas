@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example 'cue cmd -t debug -t name=test -t namespace=test -t mv=1.0.0 -t kv=1.28.0 build'.
values: {
	server: {
		image: {
			repository: "docker.io/opensign/opensignserver"
			tag:        "main"
			digest:     "sha256:9ea5502a34abf73a1f592f16a6528fe5780ccfe0facbe6569cd60991276a7940"
		}
	}
	client: {
		image: {
			repository: "docker.io/opensign/opensign"
			tag:        "main"
			digest:     "sha256:af9cb6173cdb40cba70f9608be33a032e37973f34996de0ca70777cef659c1dc"
		}
	}
	test: {
		enabled: true
		image: {
			repository: "docker.io/curlimages/curl"
			tag:        "latest"
			digest:     ""
		}
	}
}
