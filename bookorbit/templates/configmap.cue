package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#AppConfigMap: corev1.#ConfigMap & {
	#config: #Config
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-app-config"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "core"
		}
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	_useExternalDb: #config.database.mode == "external" || (!#config.postgresql.enabled && #config._hasExternalDb)

	data: {
		NODE_ENV:                    #config.config.NODE_ENV
		PORT:                        "\(#config.config.PORT)"
		APP_URL:                     #config.config.APP_URL
		TZ:                          #config.config.TZ
		PUID:                        "\(#config.config.PUID)"
		PGID:                        "\(#config.config.PGID)"
		NODE_MAX_OLD_SPACE_SIZE:     #config.config.NODE_MAX_OLD_SPACE_SIZE
		DISABLE_LOCAL_AUTH:          "\(#config.config.DISABLE_LOCAL_AUTH)"
		READ_ALOUD_MAX_OUTPUT_BYTES: #config.config.READ_ALOUD_MAX_OUTPUT_BYTES

		if #config.config.CLIENT_URL != "" {
			CLIENT_URL: #config.config.CLIENT_URL
		}
		if #config.config.CLIENT_URL == "" {
			CLIENT_URL: #config.config.APP_URL
		}

		if _useExternalDb {
			if #config.database.external.host != "" {
				POSTGRES_HOST: #config.database.external.host
			}
			POSTGRES_PORT: "\(#config.database.external.port)"
			POSTGRES_USER: #config.database.external.user
			POSTGRES_DB:   #config.database.external.database
		}
		if !_useExternalDb {
			POSTGRES_HOST: "\(#config.metadata.name)-postgresql.\(#config.metadata.namespace).svc.cluster.local"
			POSTGRES_PORT: "\(#config.config.POSTGRES_PORT)"
			POSTGRES_USER: #config.postgresql.auth.username
			POSTGRES_DB:   #config.postgresql.auth.database
		}

		if #config.config.BOOK_DOCK_PATH != "" {
			BOOK_DOCK_PATH: #config.config.BOOK_DOCK_PATH
		}
		if #config.config.LIBRARY_BROWSE_ROOT != "" {
			LIBRARY_BROWSE_ROOT: #config.config.LIBRARY_BROWSE_ROOT
		}

		if #config.config.READ_ALOUD_WORKER_URL != "" {
			READ_ALOUD_WORKER_URL: #config.config.READ_ALOUD_WORKER_URL
		}
		if #config.config.READ_ALOUD_WORKER_URL == "" && #config.readAloudWorker.enabled {
			READ_ALOUD_WORKER_URL: "http://\(#config.metadata.name)-read-aloud-worker.\(#config.metadata.namespace).svc.cluster.local:\(#config.readAloudWorker.service.port)"
		}
	}
}
