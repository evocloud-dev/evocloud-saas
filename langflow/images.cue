package main

// Container images tracked from upstream releases.
values: {
	image: {
		repository: *"docker.io/langflowai/langflow" | string
		tag:        *"1.14.1" | string
		digest:     *"" | string
	}
}
