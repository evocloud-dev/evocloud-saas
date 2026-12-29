package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/discourse/discourse" | string
		tag:        *"2026.7.8" | string
		digest:     *"sha256:ef91a41afad552c620ed8640074719e362d6955e731948ed2505f0efed53802d" | string
	}
	waitForServices: image: {
		repository: *"docker.io/library/busybox" | string
		tag:        *"1.37.0-uclibc" | string
		digest:     *"" | string
	}
	postgresql: image: {
		repository: *"docker.io/pgvector/pgvector" | string
		tag:        *"1.0.0-pg18-trixie@sha256:63e9cea029fb69c2afb405eadc3e39e40d0619028d7745d203c04fd3352d3f2d" | string
		digest:     *"" | string
	}
	redis: image: {
		repository: *"docker.io/valkey/valkey" | string
		tag:        *"9.2" | string
		digest:     *"" | string
	}
}
