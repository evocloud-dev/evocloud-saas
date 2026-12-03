// SPDX-License-Identifier: Apache-2.0
// Note that this file is required and should contain
// the values schema and the timoni workflow.

package main

import (
	templates "timoni.sh/evo-wordpress/templates"
)
module: {
	name: "evo-wordpress"
	version: "0.1.0"
}
// Define the schema for the user-supplied values.
// At runtime, Timoni injects the supplied values
// and validates them according to the Config schema.
values: templates.#Config

// Define how Timoni should build, validate and
// apply the Kubernetes resources.
timoni: {
	apiVersion: "v1alpha1"

	// Define the instance that outputs the Kubernetes resources.
	// At runtime, Timoni builds the instance and validates
	// the resulting resources according to their Kubernetes schema.
	instance: templates.#Instance & {
		// The user-supplied values are merged with the
		// default values at runtime by Timoni.
		config: values
		// These values are injected at runtime by Timoni.
		config: {
			metadata: {
				name:      string @tag(name)
				namespace: string @tag(namespace)
			}
			moduleVersion: string @tag(mv, var=moduleVersion)
			kubeVersion:   string @tag(kv, var=kubeVersion)
		}
	}

	// Pass Kubernetes resources outputted by the instance
	// to Timoni's multi-step apply.
	apply: app: [for obj in instance.objects {obj}]

	// Conditionally run the WP-CLI bootstrap Job after the app is ready.
	if instance.config.bootstrap.enabled {
		apply: bootstrap: [for obj in instance.bootstrapObjects {obj}]
	}

	// Conditionally run the plugin installer Job after app (and bootstrap) is ready.
	if instance.config.plugins.enabled && instance.config.plugins.installer.enabled {
		apply: plugins: [for obj in instance.pluginObjects {obj}]
	}
}
