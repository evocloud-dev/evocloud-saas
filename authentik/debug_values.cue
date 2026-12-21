@if(debug)

package main

// Values used by debug_tool.cue to exercise all optional resources.
// Debug example:
//   cue cmd -t debug -t name=authentik -t namespace=authentik -t mv=2026.11.0 -t kv=1.31.0 ls
//   cue cmd -t debug -t name=authentik -t namespace=authentik -t mv=2026.11.0 -t kv=1.31.0 build
values: {
	global: {
		podAnnotations: "example.com/debug": "true"
		addPrometheusAnnotations: true
	}
	authentik: {
		secret_key: "debug-secret-key"
		postgresql: {
			host:     "authentik-postgresql"
			password: "debug-password"
		}
	}
	blueprints: {
		configMaps: ["my-blueprints"]
		secrets: ["my-secret-blueprints"]
	}
	server: {
		autoscaling: enabled: true
		pdb: {
			enabled:      true
			minAvailable: 1
		}
		route: main: {
			enabled: true
			hostnames: ["authentik.example.com"]
			parentRefs: [{
				name:      "eg"
				namespace: "envoy-gateway-system"
			}]
		}
		metrics: {
			enabled: true
			serviceMonitor: enabled: true
		}
	}
	worker: {
		autoscaling: enabled: true
		pdb: {
			enabled:        true
			maxUnavailable: "50%"
		}
		metrics: {
			enabled: true
			serviceMonitor: enabled: true
		}
	}
	geoip: {
		enabled:    true
		accountId:  "123456"
		licenseKey: "debug-license-key"
	}
	prometheus: rules: enabled: true
	postgresql: {
		enabled: true
		auth: {
			password:         "debug-pg-password"
			postgresPassword: "debug-pg-admin-password"
		}
		primary: resources: {
			requests: {
				cpu:    "250m"
				memory: "256Mi"
			}
			limits: {
				memory: "512Mi"
			}
		}
	}
}
