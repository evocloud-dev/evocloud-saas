package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/jgraph/drawio" | string
		tag:        *"33.0.9@sha256:cd0eb69925067802fb74735e7730a6d5044f5d6c0405901061981c8617d51626" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | string
	}
}
