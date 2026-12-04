// SPDX-License-Identifier: Apache-2.0
@if(debug)

package main

// Debug values mirroring values.cue.
// Debug example: 'cue cmd -t debug -t name=papra -t namespace=default -t mv=1.0.3 -t kv=1.30.0 build'.
values: {
	global:            {}
	nameOverride:      ""
	fullnameOverride:  ""
	commonLabels:      {}
	commonAnnotations: {}

	replicaCount: 1

	image: {
		repository: "ghcr.io/papra-hq/papra"
		tag:        "26.7.1-rootless"
		digest:     ""
		pullPolicy: "IfNotPresent"
	}
	imagePullSecrets: []

	auth: {
		secret:            ""
		existingSecret:    ""
		secretKey:         "auth-secret"
		allowRegistration: false
	}

	server: {
		port:            1221
		publicUrl:       "https://papra.example.test"
		trustedCaSecret: ""
		trustedCaKey:    "ca.crt"
	}

	extraEnv: []
	envFrom:  []

	tasks: {
		workerEnabled:  true
		pollIntervalMs: 1000
	}

	database: {
		remoteUrl:        ""
		authTokenSecret:  ""
		authTokenKey:     "auth-token"
		encryptionSecret: ""
		encryptionKey:    "database-encryption-key"
	}

	storage: {
		driver:           "filesystem"
		encryptionSecret: ""
		encryptionKey:    "document-encryption-keys"
		s3: {
			forcePathStyle:     true
			endpoint:           ""
			region:             ""
			bucket:             ""
			existingSecret:     ""
			accessKeyIdKey:     "access-key-id"
			secretAccessKeyKey: "secret-access-key"
		}
	}

	serviceAccount: {
		create:                       true
		name:                         ""
		annotations:                  {}
		automountServiceAccountToken: false
	}

	service: {
		type:           "ClusterIP"
		port:           1221
		annotations:    {}
		ipFamilyPolicy: ""
		ipFamilies:     []
	}

	gatewayAPI: {
		enabled: true
		httpRoutes: [
			{
				parentRefs: [
					{
						name:      "shared-gtw"
						namespace: "kube-system"
					},
				]
				hostnames: [
					"papra.example.test",
				]
				rules: [
					{
						matches: [
							{
								path: {
									type:  "PathPrefix"
									value: "/"
								}
							},
						]
					},
				]
			},
		]
	}

	externalSecrets: {
		enabled:         true
		refreshInterval: "1h"
		items: [
			{
				name: "auth"
				spec: {
					secretStoreRef: {
						name: "vault-backend"
						kind: "ClusterSecretStore"
					}
					data: [
						{
							secretKey: "auth-secret"
							remoteRef: {
								key:      "papra/prod"
								property: "auth-secret"
							}
						},
					]
				}
			},
		]
	}

	probes: {
		startup: {
			enabled:          true
			path:             "/api/health"
			failureThreshold: 60
			periodSeconds:    5
			timeoutSeconds:   5
		}
		readiness: {
			enabled:          true
			path:             "/api/health"
			failureThreshold: 3
			periodSeconds:    10
			timeoutSeconds:   5
		}
		liveness: {
			enabled:          true
			path:             "/api/ping"
			failureThreshold: 3
			periodSeconds:    20
			timeoutSeconds:   5
		}
	}

	resources: {
		requests: {
			cpu:    "250m"
			memory: "512Mi"
		}
		limits: {
			cpu:    "1000m"
			memory: "1Gi"
		}
	}

	podSecurityContext: {
		runAsNonRoot:        true
		runAsUser:           1000
		runAsGroup:          1000
		fsGroup:             1000
		fsGroupChangePolicy: "OnRootMismatch"
		seccompProfile: {
			type: "RuntimeDefault"
		}
	}

	securityContext: {
		allowPrivilegeEscalation: false
		readOnlyRootFilesystem:   true
		capabilities: {
			drop: [
				"ALL",
			]
		}
	}

	podLabels:                     {}
	podAnnotations:                "cluster-autoscaler.kubernetes.io/safe-to-evict": "true"
	nodeSelector:                  {}
	tolerations:                   []
	affinity:                      {}
	topologySpreadConstraints:     []
	priorityClassName:             ""
	terminationGracePeriodSeconds: 30

	persistence: {
		enabled:       true
		existingClaim: ""
		storageClass:  ""
		size:          "5Gi"
		accessModes:   ["ReadWriteOnce"]
		retain:        true
		annotations:   {}
	}

	bootstrap: {
		enabled:        true
		email:          "admin@example.test"
		name:           "Administrator"
		password:       ""
		existingSecret: ""
		passwordKey:    "password"
	}

	runtime: {
		temporarySize: "1Gi"
		homeSize:      "256Mi"
	}
}
