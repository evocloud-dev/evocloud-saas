// SPDX-License-Identifier: Apache-2.0

@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example:
//   cue cmd -t debug -t name=gitea -t namespace=gitea -t mv=1.2.5 -t kv=1.30.0 build
values: {
	gitea: {
		appName:             "Gitea Debug"
		rootUrl:             "https://git.example.com/"
		sshDomain:           "git.example.com"
		disableRegistration: true
	}
	admin: {
		username: "gitea_admin"
		password: "change-me-securely"
		email:    "admin@example.com"
	}
	database: {
		external: {
			vendor:   "postgres"
			host:     "postgres.database.svc"
			port:     5432
			name:     "gitea"
			username: "gitea"
			password: "testpassword"
		}
	}
	gateway: {
		enabled: true
		parentRefs: [{
			name:      "gateway"
			namespace: "gateway-system"
		}]
		hostnames: ["git.example.com"]
	}
	backup: {
		enabled: true
		s3: {
			endpoint:  "https://minio.minio.svc:9000"
			bucket:    "gitea-backups"
			prefix:    "gitea"
			accessKey: "minioadmin"
			secretKey: "minioadmin"
		}
	}
}
