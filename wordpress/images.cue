// SPDX-License-Identifier: Apache-2.0

package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"docker.io/library/wordpress" | string
		tag:        *"7.1.5-apache" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	waitForDb: image: {
		repository: *"docker.io/library/busybox" | string
		tag:        *"1.37" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	mysql: image: {
		repository: *"docker.io/library/mysql" | string
		tag:        *"26.10.0" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	objectCache: {
		redis: image: {
			repository: *"docker.io/valkey/valkey" | string
			tag:        *"9.2" | string
			digest:     *"" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
		memcached: image: {
			repository: *"docker.io/library/memcached" | string
			tag:        *"1.6.45" | string
			digest:     *"" | string
			pullPolicy: *"IfNotPresent" | "Always" | "Never"
		}
	}
	bootstrap: image: {
		repository: *"docker.io/library/wordpress" | string
		tag:        *"cli-php8.6" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	wpCron: cronJob: image: {
		repository: *"docker.io/curlimages/curl" | string
		tag:        *"8.23.0" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	plugins: installer: image: {
		repository: *"docker.io/library/wordpress" | string
		tag:        *"cli-php8.6" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	metrics: image: {
		repository: *"docker.io/lusotycoon/apache-exporter" | string
		tag:        *"v1.0.8" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	backup: images: {
		worker:   *"docker.io/library/mysql:8.4" | string
		archiver: *"docker.io/library/alpine:3.22" | string
		uploader: *"docker.io/helmforge/mc:1.0.0" | string
	}
}
