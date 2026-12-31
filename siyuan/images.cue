package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/b3log/siyuan" | string
		tag:        *"v3.9.1" | string
		digest:     *"" | string
	}
}
