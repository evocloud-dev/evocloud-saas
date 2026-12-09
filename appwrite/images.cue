package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/appwrite/appwrite" | string
		tag:        *"2.7.4" | string
		digest:     *"" | string
	}
	console: image: {
		repository: *"docker.io/appwrite/new" | string
		tag:        *"1.2.181-self-hosted" | string
		digest:     *"" | string
	}
	initImage: {
		repository: *"docker.io/library/busybox" | string
		tag:        *"1.37" | string
		digest:     *"" | string
	}
	mariadb: image: {
		repository: *"docker.io/library/mariadb" | string
		tag:        *"13.0.2" | string
		digest:     *"" | string
	}
	redis: image: {
		repository: *"docker.io/library/redis" | string
		tag:        *"8.10.3" | string
		digest:     *"" | string
	}
}
