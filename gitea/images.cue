// SPDX-License-Identifier: Apache-2.0

package main

// The container images tracked from the upstream releases,
// mirroring the Gitea Helm chart values.yaml.
values: {
	image: {
		repository: *"docker.io/gitea/gitea" | string
		tag:        *"28.4.0-rootless" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	volumePermissions: image: {
		repository: *"docker.io/library/busybox" | string
		tag:        *"1.37" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	waitImage: {
		repository: *"docker.io/library/busybox" | string
		tag:        *"1.37" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	postgresql: image: {
		repository: *"docker.io/library/postgres" | string
		tag:        *"18.7-trixie" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	mysql: image: {
		repository: *"docker.io/library/mysql" | string
		tag:        *"26.10.0" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	valkey: image: {
		registry:   *"docker.io" | string
		repository: *"valkey/valkey" | string
		tag:        *"8.1-alpine" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	cloudnativePG: image: {
		registry:   *"ghcr.io" | string
		repository: *"cloudnative-pg/postgresql" | string
		tag:        *"18.0" | string
	}
}
