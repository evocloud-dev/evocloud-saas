package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"ghcr.io/pixlcore/xyops" | string
		tag:        *"v1.1.22" | string
		digest:     *"" | string
	}
}
