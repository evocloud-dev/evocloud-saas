package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/collabora/code" | string
		tag:        *"26.04.7.1.1" | string
		digest:     *"sha256:4bd55e0ce1d019bd491c661136c69eac51d8e2d0b273ce3d3da33f54f2fc798d" | string
	}
	test: image: {
		repository: *"docker.io/curlimages/curl" | string
		tag:        *"8.21.0" | string
		digest:     *"sha256:7c12af72ceb38b7432ab85e1a265cff6ae58e06f95539d539b654f2cfa64bb13" | string
	}
}
