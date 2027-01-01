package main

// Default container images tracked from upstream releases.
values: {
	image: {
		repository: *"ghcr.io/papra-hq/papra" | string
		tag:        *"26.8.0-rootless" | string
		digest:     *"" | string
	}
}
