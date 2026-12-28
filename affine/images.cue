package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"ghcr.io/toeverything/affine" | string
		tag:        *"0.27.5" | string
		digest:     *"" | string
	}
	postgresql: image: {
		repository: *"pgvector/pgvector" | string
		tag:        *"1.0.0-pg19-bookworm@sha256:986cfc0c9d6b25fd349053f44464ca2b0799593ceecadc47faf67c99059e8e61" | string
		digest:     *"" | string
	}
	redis: image: {
		repository: *"docker.io/valkey/valkey" | string
		tag:        *"9.2" | string
		digest:     *"" | string
	}
}