package templates

import (
	"crypto/sha256"
	"encoding/hex"
	corev1 "k8s.io/api/core/v1"
)

#AppwriteSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config._fullname)-secret"
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		if #config.appwrite.openSslKeyV1 != "" {
			"appwrite-openssl-key": #config.appwrite.openSslKeyV1
		}
		if #config.appwrite.openSslKeyV1 == "" {
			"appwrite-openssl-key": hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.metadata.name)/appwrite-openssl-key"))
		}
		if #config.appwrite.jwtSecret != "" {
			"appwrite-jwt-secret": #config.appwrite.jwtSecret
		}
		if #config.appwrite.jwtSecret == "" {
			"appwrite-jwt-secret": hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.metadata.name)/appwrite-jwt-secret-1")) + hex.Encode(sha256.Sum256("\(#config.metadata.namespace)/\(#config.metadata.name)/appwrite-jwt-secret-2"))
		}
		if #config.appwrite.smtp.host != "" && #config.appwrite.smtp.password != "" && #config.appwrite.smtp.existingSecret == "" {
			"smtp-password": #config.appwrite.smtp.password
		}
	}
}

#DatabaseSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config._fullname)-database"
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		"mariadb-root-password": #config.database.external.rootPassword
	}
}

#RedisSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config._fullname)-redis"
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		"redis-password": #config.cache.external.password
	}
}

#BackupSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config._backupSecretName
		namespace: #config.metadata.namespace
		labels:    #config._labels
		if len(#config._baseAnnotations) > 0 {
			annotations: #config._baseAnnotations
		}
	}
	type: corev1.#SecretTypeOpaque
	stringData: {
		(#config.backup.s3.existingSecretAccessKeyKey): #config.backup.s3.accessKey
		(#config.backup.s3.existingSecretSecretKeyKey): #config.backup.s3.secretKey
	}
}
