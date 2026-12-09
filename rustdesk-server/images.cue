package main

// The container image tracked from the upstream RustDesk Server OSS releases.
values: {
	image: {
		repository: *"docker.io/rustdesk/rustdesk-server" | string
		tag:        *"1.1.16" | string
		digest:     *"" | string
	}
}
