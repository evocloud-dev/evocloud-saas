package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#Secret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name: #config.metadata.name
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/part-of": "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.global.secretAnnotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.global.secretAnnotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.global.secretAnnotations {
					(k): v
				}
			}
		}
	}
	type: "Opaque"
	stringData: {
		if #config.authentik.log_level != "" {
			AUTHENTIK_LOG_LEVEL: #config.authentik.log_level
		}
		if #config.authentik.secret_key != "" {
			AUTHENTIK_SECRET_KEY: #config.authentik.secret_key
		}
		if #config.authentik.events.context_processors.geoip != "" {
			AUTHENTIK_EVENTS__CONTEXT_PROCESSORS__GEOIP: #config.authentik.events.context_processors.geoip
		}
		if #config.authentik.events.context_processors.asn != "" {
			AUTHENTIK_EVENTS__CONTEXT_PROCESSORS__ASN: #config.authentik.events.context_processors.asn
		}
		if #config.authentik.web.path != "" {
			AUTHENTIK_WEB__PATH: #config.authentik.web.path
		}
		if #config.authentik.email.host != "" {
			AUTHENTIK_EMAIL__HOST: #config.authentik.email.host
		}
		AUTHENTIK_EMAIL__PORT: "\(#config.authentik.email.port)"
		if #config.authentik.email.username != "" {
			AUTHENTIK_EMAIL__USERNAME: #config.authentik.email.username
		}
		if #config.authentik.email.password != "" {
			AUTHENTIK_EMAIL__PASSWORD: #config.authentik.email.password
		}
		AUTHENTIK_EMAIL__USE_TLS: "\(#config.authentik.email.use_tls)"
		AUTHENTIK_EMAIL__USE_SSL: "\(#config.authentik.email.use_ssl)"
		AUTHENTIK_EMAIL__TIMEOUT: "\(#config.authentik.email.timeout)"
		if #config.authentik.email.from != "" {
			AUTHENTIK_EMAIL__FROM: #config.authentik.email.from
		}
		if #config.authentik.outposts.container_image_base != "" {
			AUTHENTIK_OUTPOSTS__CONTAINER_IMAGE_BASE: #config.authentik.outposts.container_image_base
		}
		AUTHENTIK_ERROR_REPORTING__ENABLED: "\(#config.authentik.error_reporting.enabled)"
		if #config.authentik.error_reporting.environment != "" {
			AUTHENTIK_ERROR_REPORTING__ENVIRONMENT: #config.authentik.error_reporting.environment
		}
		AUTHENTIK_ERROR_REPORTING__SEND_PII: "\(#config.authentik.error_reporting.send_pii)"
		if #config.authentik.postgresql.host != "" {
			AUTHENTIK_POSTGRESQL__HOST: #config.authentik.postgresql.host
		}
		if #config.authentik.postgresql.name != "" {
			AUTHENTIK_POSTGRESQL__NAME: #config.authentik.postgresql.name
		}
		if #config.authentik.postgresql.user != "" {
			AUTHENTIK_POSTGRESQL__USER: #config.authentik.postgresql.user
		}
		if #config.authentik.postgresql.password != "" {
			AUTHENTIK_POSTGRESQL__PASSWORD: #config.authentik.postgresql.password
		}
		AUTHENTIK_POSTGRESQL__PORT: "\(#config.authentik.postgresql.port)"
		if #config.geoip.enabled && #config.geoip.existingSecret.secretName == "" {
			GEOIPUPDATE_ACCOUNT_ID:  #config.geoip.accountId
			GEOIPUPDATE_LICENSE_KEY: #config.geoip.licenseKey
		}
	}
}
