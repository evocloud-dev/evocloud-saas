// REFERENCE: https://github.com/jitsi-contrib/jitsi-scaler/blob/main/values.yaml
// https://github.com/jitsi-contrib/jitsi-helm/blob/main/values.yaml

package main

values: {
	// ------------------------------------------------------------------------------
	// GLOBAL CONFIGURATION
	// ------------------------------------------------------------------------------
	global: {
		clusterDomain: "cluster.local"
		podLabels: {}
		podAnnotations: {}
	}

	serviceAccount: {
		// Specifies whether a service account should be created
		create: true
		// Annotations to add to the service account
		annotations: {}
		// The name of the service account to use.
		// If not set and create is true, a name is generated using the fullname
		// template.
		name: ""
	}

	// ------------------------------------------------------------------------------
	// HAPROXY CONFIGURATION
	//
	// This is the entry point for all users. It handles room-based sticky routing.
	// ------------------------------------------------------------------------------
	haproxy: {
		enabled:      true
		replicaCount: 2

		image: {
			repository: "haproxy"
			tag:        "3.5-alpine"
			pullPolicy: "IfNotPresent"
			pullSecrets: []
		}

		service: {
			type: "ClusterIP"
			port: 8080
			annotations: {}
		}

		servicePeers: {
			port: 8090
		}

		backend: {
			// If you update the Jitsi web port, update this port accordingly.
			port: 8000
		}
        // We are using the PaaS provided shared gateway
		gateway: {
			enabled: true
			// Update to match your gateway class name
			gatewayClassName: "envoy-gateway-class"
			annotations: {}
			parentRefs: [
				{
					name:      "shared-gtw"
					namespace: "evocloud-ns"
				},
			]
			hostnames: ["jitsi.example.com"]
			paths: ["/"]
		}

		livenessProbe: {
			httpGet: {
				path: "/"
				port: 8080
			}
		}

		readinessProbe: {
			httpGet: {
				path: "/"
				port: 8080
			}
		}

		affinity: {}
		annotations: {}
		// HAProxy never talks to the Kubernetes API (it routes by cluster DNS), so the
		// ServiceAccount token is not mounted by default, keeping it out of the pod.
		automountServiceAccountToken: false
		extraEnvs: {}
		extraVolumes: []
		extraVolumeMounts: []
		hostAliases: []
		labels: {}
		nodeSelector: {}
		resources: {
			limits: {
				memory: "512Mi"
				cpu:    "500m"
			}
			requests: {
				memory: "128Mi"
				cpu:    "100m"
			}
		}
		podAnnotations: {}
		podLabels: {}
		// HAProxy runs rootless with a read-only root filesystem, matching the
		// hardened Jitsi containers. The default config logs to stdout, binds only
		// the unprivileged service.port / servicePeers.port, and opens no stats
		// socket or chroot, so it needs no Linux capabilities and no writable path
		// beyond the /tmp emptyDir the StatefulSet mounts. A custom config that adds
		// a stats socket or chroot must add its own writable mount via extraVolumes.
		podSecurityContext: {
			fsGroup: 1000
		}
		securityContext: {
			allowPrivilegeEscalation: false
			capabilities: {
				drop: ["ALL"]
			}
			privileged:             false
			readOnlyRootFilesystem: true
			runAsGroup:             1000
			runAsNonRoot:           true
			runAsUser:              1000
			seccompProfile: {
				type: "RuntimeDefault"
			}
		}
		tolerations: []
	}

	// ------------------------------------------------------------------------------
	// DEFAULT JITSI CONFIGURATION
	//
	// This master template ensures all Jitsi shards share the same base settings.
	//
	// See values.yaml in jitsi-helm for possible values:
	//   https://github.com/jitsi-contrib/jitsi-helm/blob/main/values.yaml
	// ------------------------------------------------------------------------------
	jitsiDefaults: {
		// Where Jitsi Web UI is made available
		// such as https://jitsi.example.com
		publicURL: "https://jitsi.example.com"

		//  Where TURN service is made available
		// such as turn.example.com
		turnHost: ""
		tz:       "UTC"

		image: {
			tag:        "stable-11653"
			pullPolicy: "IfNotPresent"
		}

		websockets: {
			xmpp: {
				enabled: true
			}
		}

		prosody: {
			image: {
				repository: "ghcr.io/jitsi/prosody"
				tag:        ""
				pullPolicy: ""
			}
			resources: {
				requests: {
					cpu:    "100m"
					memory: "128Mi"
				}
				limits: {
					cpu:    "500m"
					memory: "512Mi"
				}
			}
		}

		jicofo: {
			image: {
				repository: "ghcr.io/jitsi/jicofo"
				tag:        ""
				pullPolicy: ""
			}
			resources: {
				requests: {
					cpu:    "100m"
					memory: "256Mi"
				}
				limits: {
					cpu:    "500m"
					memory: "512Mi"
				}
			}
		}

		web: {
			image: {
				repository: "ghcr.io/jitsi/web"
				tag:        ""
				pullPolicy: ""
			}
			resources: {
				requests: {
					cpu:    "100m"
					memory: "128Mi"
				}
				limits: {
					cpu:    "500m"
					memory: "512Mi"
				}
			}
			gateway: {
				enabled: false
			}
			ingress: {
				enabled: false
			}
		}

		octo: {
			enabled: true
		}
	}

	// ------------------------------------------------------------------------------
	// DEFAULT JVB CONFIGURATION
	// ------------------------------------------------------------------------------
	jvbDefaults: {
		replicaCount:  1
		portRangeSize: 2

		// The first port of the range (UDPPort) is located within each shard.
		// By the way, these are the default values. You can change them or use another
		// method (instead of useHostPort) in your custom values file according to your
		// environment.

		image: {
			repository: "ghcr.io/jitsi/jvb"
			tag:        ""
			pullPolicy: ""
		}

		resources: {
			requests: {
				cpu:    "200m"
				memory: "512Mi"
			}
			limits: {
				cpu:    "1000m"
				memory: "1Gi"
			}
		}

		useHostPort: true
		service: {
			enabled: false
		}
	}

	// ------------------------------------------------------------------------------
	// SHARD CONFIGURATION
	//
	// - Toggle shards 'true' to deploy capacity.
	// - Each enabled shard will deploy a full Jitsi stack.
	// ------------------------------------------------------------------------------
	shard0: jitsiDefaults & {
		// Dont disable shard0 if there are enabled aux services.
		enabled: true
		jvb: jvbDefaults & {
			UDPPort: 10000
		}

		// Auxiliary services
		coturn: {
			enabled:      true
			replicaCount: 1
			image: {
				repository: "coturn/coturn"
				tag:        "4.19.1"
				pullPolicy: ""
			}
			allowedPeerIPs: []
			// TURNS (TURN over TLS) configuration
			// Relay ports use pod networking (internal cluster access only).
			// - TCP/443 is exposed via LoadBalancer service for TURNS control connection
			// - UDP relay ports remain internal on pod IP
			// - JVB sends media to relay via internal pod-to-pod UDP
			// - Requires coturn.allowedPeerIPs set to pod/node CIDR for relay to JVB
			turns: {
				enabled: false
				relayPortRange: {
					min: 50000
					max: 54999
				}
				certificate: {
					// Create Certificate resource using cert-manager
					create: true
					// ClusterIssuer or Issuer to use
					issuerRef: {
						name:  "letsencrypt-prod"
						kind:  "ClusterIssuer"
						group: "cert-manager.io"
					}
					// Or use existing TLS secret (requires tls.crt and tls.key)
					existingSecretName: ""

					// ACME challenge proxy - enables certificate validation when
					// TURN runs on separate IP from ingress controller
					// This will proxy ACME challenges to the specified ingress
					// Requires Kubernetes native sidecar containers support
					acmeProxy: {
						enabled: false
						// Internal cluster address of ingress controller
						// Defaults to traefik service in "traefik" namespace
						target:     "traefik.traefik.svc.cluster.local"
						targetPort: 80
					}
				}
			}
		}
	}

	shard1: jitsiDefaults & {
		enabled: true
		jvb: jvbDefaults & {
			UDPPort: 10100
		}
	}

	shard2: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10200
		}
	}

	shard3: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10300
		}
	}

	shard4: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10400
		}
	}

	shard5: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10500
		}
	}

	shard6: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10600
		}
	}

	shard7: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10700
		}
	}

	shard8: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10800
		}
	}

	shard9: jitsiDefaults & {
		enabled: false
		jvb: jvbDefaults & {
			UDPPort: 10900
		}
	}
}
