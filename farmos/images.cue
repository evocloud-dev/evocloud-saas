package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/farmos/farmos" | string
		tag:        *"4.1.1@sha256:98b50b7194f21262442e7ac39a945e93361cb3853168ee405a999e4c3698b1fc" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | string
	}
	postgresql: {
		image: {
			repository: *"docker.io/library/postgres" | string
			tag:        *"16-alpine" | string
			digest:     *"" | string
			pullPolicy: *"IfNotPresent" | string
		}
	}
}
