package main

// The container images tracked from the upstream releases.
values: {
	image: {
		repository: *"ghcr.io/linuxserver/grav" | string
		tag:        *"2.2.48" | string
		digest:     *"sha256:73945719cbe4d18ff7268982c68ab757e33227d610468cccb60277d64525d9a0" | string
	}
}
