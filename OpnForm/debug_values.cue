@if(debug)

package main

// Debug values mirroring values.cue
values: {
	opnform: {
		appName:            "OpnForm"
		appEnv:             "production"
		appDebug:           false
		appUrl:             "http://localhost:3000"
		frontUrl:           "http://localhost:3000"
		publicApiBase:      "/api"
		trustedProxies:     "*"
		appKey:             "base64:dGhpcy1pcy1hLWRlZmF1bHQtMzItYnl0ZS1hcHBrZXk="
		jwtSecret:          "GENERATE_JWT_SECRET_OR_OVERRIDE_IN_VALUES"
		frontApiSecret:     "GENERATE_FRONT_API_SECRET_OR_OVERRIDE_IN_VALUES"
		passportPrivateKey: ""
		passportPublicKey:  ""
		extraEnv: []
		extraEnvFrom: []
	}

	api: {
		replicaCount: 1
		image: {
			repository: "jhumanj/opnform-api"
			tag:        "latest"
			digest:     ""
			pullPolicy: "IfNotPresent"
		}
		php: {
			memoryLimit:       "1G"
			maxExecutionTime:  "600"
			uploadMaxFilesize: "64M"
			postMaxSize:       "64M"
		}
		resources: {
			requests: {
				cpu:    "100m"
				memory: "256Mi"
			}
			limits: {
				cpu:    "1000m"
				memory: "1Gi"
			}
		}
		autoscaling: {
			enabled:                        false
			minReplicas:                    2
			maxReplicas:                    5
			targetCPUUtilizationPercentage: 70
		}
		podDisruptionBudget: {
			enabled:      false
			minAvailable: 1
		}
	}

	ui: {
		replicaCount: 1
		image: {
			repository: "jhumanj/opnform-client"
			tag:        "latest"
			digest:     ""
			pullPolicy: "IfNotPresent"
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
		autoscaling: {
			enabled:                        false
			minReplicas:                    2
			maxReplicas:                    5
			targetCPUUtilizationPercentage: 70
		}
		podDisruptionBudget: {
			enabled:      false
			minAvailable: 1
		}
	}

	nginx: {
		replicaCount: 1
		image: {
			repository: "nginx"
			tag:        "1.31.10-alpine"
			digest:     ""
			pullPolicy: "IfNotPresent"
		}
		resources: {
			requests: {
				cpu:    "50m"
				memory: "64Mi"
			}
			limits: {
				cpu:    "200m"
				memory: "128Mi"
			}
		}
		autoscaling: {
			enabled:                        false
			minReplicas:                    2
			maxReplicas:                    5
			targetCPUUtilizationPercentage: 70
		}
		podDisruptionBudget: {
			enabled:      false
			minAvailable: 1
		}
	}

	worker: {
		enabled:      true
		replicaCount: 1
		image: {
			repository: "jhumanj/opnform-api"
			tag:        "latest"
			digest:     ""
			pullPolicy: "IfNotPresent"
		}
		terminationGracePeriodSeconds: 60
		resources: {
			requests: {
				cpu:    "100m"
				memory: "256Mi"
			}
			limits: {
				cpu:    "1000m"
				memory: "1Gi"
			}
		}
	}

	scheduler: {
		enabled: true
		image: {
			repository: "jhumanj/opnform-api"
			tag:        "latest"
			digest:     ""
			pullPolicy: "IfNotPresent"
		}
		resources: {
			requests: {
				cpu:    "50m"
				memory: "128Mi"
			}
			limits: {
				cpu:    "200m"
				memory: "256Mi"
			}
		}
	}

	migration: {
		enabled: true
	}

	postgresql: {
		enabled:      true
		architecture: "standalone"
		image: {
			repository: "docker.io/library/postgres"
			tag:        "16-alpine"
			digest:     ""
			pullPolicy: "IfNotPresent"
		}
		auth: {
			database: "opnform"
			username: "opnform"
			password: "opnform_secret"
		}
		resources: {
			requests: {
				cpu:    "100m"
				memory: "256Mi"
			}
			limits: {
				cpu:    "1000m"
				memory: "1Gi"
			}
		}
		standalone: {
			persistence: {
				enabled:          true
				size:             "8Gi"
				storageClassName: ""
			}
		}
		external: {
			enabled:        false
			host:           ""
			port:           5432
			database:       "opnform"
			username:       "opnform"
			existingSecret: ""
			passwordKey:    "password"
		}
	}

	redis: {
		enabled:      true
		architecture: "standalone"
		image: {
			repository: "docker.io/library/redis"
			tag:        "7-alpine"
			digest:     ""
			pullPolicy: "IfNotPresent"
		}
		auth: {
			enabled:  false
			password: ""
		}
		resources: {
			requests: {
				cpu:    "50m"
				memory: "128Mi"
			}
			limits: {
				cpu:    "500m"
				memory: "512Mi"
			}
		}
		standalone: {
			persistence: {
				enabled:          true
				size:             "1Gi"
				storageClassName: ""
			}
		}
		external: {
			enabled:        false
			host:           ""
			port:           6379
			database:       0
			existingSecret: ""
			passwordKey:    "redis-password"
		}
	}

	smtp: {
		enabled:        false
		host:           ""
		port:           587
		encryption:     "tls"
		fromAddress:    "notifications@example.com"
		fromName:       "OpnForm"
		existingSecret: ""
		usernameKey:    "username"
		passwordKey:    "password"
	}

	objectStorage: {
		provider: "local"
		persistence: {
			enabled:          true
			size:             "10Gi"
			storageClassName: ""
			accessMode:       "ReadWriteOnce"
		}
		s3: {
			bucket:         ""
			region:         "us-east-1"
			endpoint:       ""
			forcePathStyle: false
			existingSecret: ""
			accessKeyKey:   "access-key"
			secretKeyKey:   "secret-key"
		}
	}

	gatewayAPI: {
		enabled: true
		parentRefs: [
			{
				name:      "shared-gateway"
				namespace: "gateway-system"
			},
		]
		hostnames: [
			"forms.example.com",
		]
	}

	externalSecrets: {
		enabled:         true
		refreshInterval: "1h"
		items: [
			{
				name: "app"
				spec: {
					secretStoreRef: {
						name: "vault-backend"
						kind: "ClusterSecretStore"
					}
					target: {
						name: "opnform-secret"
					}
					data: [
						{
							secretKey: "APP_KEY"
							remoteRef: {
								key:      "opnform/prod"
								property: "APP_KEY"
							}
						},
					]
				}
			},
		]
	}

	podSecurityContext: {
		fsGroup:             33
		fsGroupChangePolicy: "OnRootMismatch"
		seccompProfile: {
			type: "RuntimeDefault"
		}
	}

	securityContext: {
		allowPrivilegeEscalation: false
		privileged:               false
		capabilities: {
			drop: [
				"ALL",
			]
			add: [
				"CHOWN",
				"DAC_OVERRIDE",
				"FOWNER",
				"NET_BIND_SERVICE",
				"SETGID",
				"SETUID",
			]
		}
	}

	nodeSelector: {}
	tolerations: []
	affinity: {}
	topologySpreadConstraints: []

	test: {
		enabled: false
	}
}
