package main

// The container images tracked from the upstream releases.
values: {
	image: {
		registry:   *"code.forgejo.org" | string
		repository: *"forgejo/forgejo" | string
		tag:        *"15.0.12" | string
		digest:     *"" | string
		rootless:   *true | bool
	}
	test: image: {
		name: *"busybox" | string
		tag:  *"latest" | string
	}
}
