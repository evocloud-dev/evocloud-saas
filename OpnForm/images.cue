package main

// Default container images tracked from upstream
values: {
	api: image: {
		repository: *"jhumanj/opnform-api" | string
		tag:        *"latest" | string
		digest:     *"" | string
	}
	nginx: image: {
		repository: *"nginx" | string
		tag:        *"1.31.10-alpine" | string
		digest:     *"" | string
	}
	ui: image: {
		repository: *"jhumanj/opnform-client" | string
		tag:        *"latest" | string
		digest:     *"" | string
	}
	worker: image: {
		repository: *"jhumanj/opnform-api" | string
		tag:        *"latest" | string
		digest:     *"" | string
	}
	scheduler: image: {
		repository: *"jhumanj/opnform-api" | string
		tag:        *"latest" | string
		digest:     *"" | string
	}
	postgresql: image: {
		repository: *"docker.io/library/postgres" | string
		tag:        *"16-alpine" | string
		digest:     *"" | string
	}
	redis: image: {
		repository: *"docker.io/library/redis" | string
		tag:        *"7-alpine" | string
		digest:     *"" | string
	}
	test: image: {
		repository: *"curlimages/curl" | string
		tag:        *"8.21.0" | string
		digest:     *"" | string
	}
}
