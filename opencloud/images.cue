// SPDX-License-Identifier: Apache-2.0

package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/opencloudeu/opencloud" | string
		tag:        *"9.1.2" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	metrics: image: {
		repository: *"docker.io/library/node" | string
		tag:        *"26.15.1-alpine3.25" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	server: tls: initImage: {
		repository: *"docker.io/alpine/openssl" | string
		tag:        *"3.5.9" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
}
