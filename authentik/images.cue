package main

// The container images tracked from the upstream releases.
values: {
	global: image: {
		repository: *"ghcr.io/goauthentik/server" | string
		tag:        *"2026.11.1" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
	geoip: image: {
		repository: *"ghcr.io/maxmind/geoipupdate" | string
		tag:        *"v8.0.0" | string
		digest:     *"" | string
		pullPolicy: *"IfNotPresent" | "Always" | "Never"
	}
}
