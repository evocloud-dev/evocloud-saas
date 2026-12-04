// SPDX-License-Identifier: Apache-2.0

package main

// The container image tracked from the upstream Transmute release.
values: {
	image: {
		repository: *"ghcr.io/transmute-app/transmute" | string
		tag:        *"v2.1.1" | string
		digest:     *"" | string
	}
}
