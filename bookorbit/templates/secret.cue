package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#AppSecret: corev1.#Secret & {
	#config: #Config
	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-app-secrets"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "secrets"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	type: "Opaque"
	stringData: {
		if #config.database.external.password != "" {
			POSTGRES_PASSWORD: #config.database.external.password
		}
		if #config.database.external.password == "" {
			POSTGRES_PASSWORD: #config.secrets.POSTGRES_PASSWORD
		}
		JWT_SECRET:            #config.secrets.JWT_SECRET
		SETUP_BOOTSTRAP_TOKEN: #config.secrets.SETUP_BOOTSTRAP_TOKEN
		if #config.database.external.url != "" {
			DATABASE_URL: #config.database.external.url
		}
		if #config.database.external.url == "" && #config.secrets.DATABASE_URL != "" {
			DATABASE_URL: #config.secrets.DATABASE_URL
		}
		if #config.secrets.READ_ALOUD_WORKER_TOKEN != "" {
			READ_ALOUD_WORKER_TOKEN: #config.secrets.READ_ALOUD_WORKER_TOKEN
		}
		if #config.secrets.READ_ALOUD_CTC_SERVER_API_KEY != "" {
			READ_ALOUD_CTC_SERVER_API_KEY: #config.secrets.READ_ALOUD_CTC_SERVER_API_KEY
		}
		if #config.secrets.EMAIL_ENCRYPTION_KEY != "" {
			EMAIL_ENCRYPTION_KEY: #config.secrets.EMAIL_ENCRYPTION_KEY
		}
		if #config.secrets.BOOK_REQUEST_ENCRYPTION_KEY != "" {
			BOOK_REQUEST_ENCRYPTION_KEY: #config.secrets.BOOK_REQUEST_ENCRYPTION_KEY
		}
		if #config.secrets.AI_ENCRYPTION_KEY != "" {
			AI_ENCRYPTION_KEY: #config.secrets.AI_ENCRYPTION_KEY
		}
	}
}

#PostgreSQLSecret: {
	#config: #Config
	secret: corev1.#Secret & {
		apiVersion: "v1"
		kind:       "Secret"
		metadata: {
			name:      "\(#config.metadata.name)-postgresql"
			namespace: #config.metadata.namespace
			labels:    #config.metadata.labels & {
				"app.kubernetes.io/component": "postgresql"
			}
			if #config.metadata.annotations != _|_ {
				annotations: #config.metadata.annotations
			}
		}
		type: "Opaque"
		stringData: {
			if #config.postgresql.auth.password != "" {
				POSTGRES_PASSWORD: #config.postgresql.auth.password
			}
			if #config.postgresql.auth.password == "" {
				POSTGRES_PASSWORD: #config.secrets.POSTGRES_PASSWORD
			}
		}
	}
}
