package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#AppSecret: corev1.#Secret & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "Secret"
	metadata:   #config.components.secret
	type:       corev1.#SecretTypeOpaque
	stringData: {
		APP_KEY:          #config.opnform.appKey
		JWT_SECRET:       #config.opnform.jwtSecret
		FRONT_API_SECRET: #config.opnform.frontApiSecret
		NUXT_API_SECRET:  #config.opnform.frontApiSecret
		if #config.postgresql.enabled {
			DB_PASSWORD: #config.postgresql.auth.password
		}
		if #config.redis.enabled && #config.redis.auth.password != "" {
			REDIS_PASSWORD: #config.redis.auth.password
		}
		if #config.opnform.passportPrivateKey != "" {
			PASSPORT_PRIVATE_KEY: #config.opnform.passportPrivateKey
		}
		if #config.opnform.passportPublicKey != "" {
			PASSPORT_PUBLIC_KEY: #config.opnform.passportPublicKey
		}
	}
}
