package main

// Default container images tracked from upstream releases.
values: {
	image: {
		repository: *"ghcr.io/papra-hq/papra" | string
		tag:        *"26.7.1-rootless" | string
		digest:     *"" | string
	}
}
