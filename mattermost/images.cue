package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/mattermost/mattermost-enterprise-edition" | string
		tag:        *"release-12.1" | string
		digest:     *"sha256:9eab4f5957e54d5547e1af419674217038a25629158e7a67a5a793eb617ae1fa" | string
	}
}
