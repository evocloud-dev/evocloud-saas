package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/castopod/castopod" | string
		tag:        *"1.15.7" | string
		digest:     *"" | string
	}
	mariadb: image: {
		repository: *"docker.io/library/mariadb" | string
		tag:        *"13.1.2" | string
		digest:     *"" | string
	}
	redis: image: {
		repository: *"docker.io/valkey/valkey" | string
		tag:        *"9.2" | string
		digest:     *"" | string
	}
	backup: images: {
		archiver: {
			repository: *"docker.io/library/busybox" | string
			tag:        *"1.37" | string
			digest:     *"" | string
		}
		uploader: {
			repository: *"docker.io/helmforge/mc" | string
			tag:        *"1.0.0" | string
			digest:     *"" | string
		}
	}
}
