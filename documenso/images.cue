package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: "ghcr.io/documenso/documenso"
		tag:        "v2.23.1"
		digest:     "sha256:0a3221a7075fd88f029bfb132c1bf863f70cc8b2c2302535b983b6b47eca52c2"
	}
	waitForServices: image: {
		repository: "docker.io/library/busybox"
		tag:        "1.38.0"
		digest:     "sha256:850f8d5ddea5167d5818f023fbbf809d9dcffc9d3c844e597e26b27b401ab7d5"
	}
	postgresql: image: {
		repository: "docker.io/library/postgres"
		tag:        "18.7-trixie"
	}
	redis: image: {
		repository: "docker.io/valkey/valkey"
		tag:        "9.2"
	}
	inbucket: image: {
		repository: "docker.io/inbucket/inbucket"
		tag:        "main"
		digest:     "sha256:bcbdd450835688f45bcc1fbe0cdd2876422e0c92548b91dd5aa5ecda926b8ee9"
	}
}
