package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#CnpgUrlsSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-cnpg-main-urls"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	type: "Opaque"
	stringData: {
		host:     "\(#config.metadata.name)-cnpg-main-rw"
		jdbc:     "jdbc:postgresql://\(#config.metadata.name)-cnpg-main-rw:5432/\(#config.cnpg.main.database)"
		nossl:    "postgresql://\(#config.cnpg.main.user):\(#config.cnpg.main.password)@\(#config.metadata.name)-cnpg-main-rw:5432/\(#config.cnpg.main.database)?sslmode=disable"
		porthost: "\(#config.metadata.name)-cnpg-main-rw:5432"
		std:      "postgresql://\(#config.cnpg.main.user):\(#config.cnpg.main.password)@\(#config.metadata.name)-cnpg-main-rw:5432/\(#config.cnpg.main.database)"
	}
}

#CnpgUserSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-cnpg-main-user"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	type: "kubernetes.io/basic-auth"
	stringData: {
		username: #config.cnpg.main.user
		password: #config.cnpg.main.password
	}
}

#CnpgCluster: {
	#config: #Config

	apiVersion: "postgresql.cnpg.io/v1"
	kind:       "Cluster"
	metadata: {
		name:      "\(#config.metadata.name)-cnpg-main"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels & {
			"app.kubernetes.io/component": "postgresql"
			"cnpg.io/reload":              "on"
		}
		annotations: {
			if #config.metadata.annotations != _|_ {
				#config.metadata.annotations
			}
			"cnpg.io/hibernation":              "off"
			"cnpg.io/skipEmptyWalArchiveCheck": "enabled"
		}
	}
	spec: {
		imageName:             #config.cnpg.main.image.reference
		postgresUID:           #config.cnpg.main.postgresUID
		postgresGID:           #config.cnpg.main.postgresGID
		enableSuperuserAccess: true
		primaryUpdateStrategy: "unsupervised"
		primaryUpdateMethod:   "switchover"
		logLevel:              "info"
		instances:             #config.cnpg.main.instances
		nodeMaintenanceWindow: {
			inProgress: false
			reusePVC:   true
		}
		resources: #config.cnpg.main.resources
		storage: pvcTemplate: {
			accessModes: ["ReadWriteOnce"]
			if #config.cnpg.main.storageClass != "" {
				storageClassName: #config.cnpg.main.storageClass
			}
			resources: requests: storage: #config.cnpg.main.storage
		}
		walStorage: pvcTemplate: {
			accessModes: ["ReadWriteOnce"]
			if #config.cnpg.main.storageClass != "" {
				storageClassName: #config.cnpg.main.storageClass
			}
			resources: requests: storage: #config.cnpg.main.walStorage
		}
		bootstrap: initdb: {
			secret: name:  "\(#config.metadata.name)-cnpg-main-user"
			database:      #config.cnpg.main.database
			owner:         #config.cnpg.main.user
			dataChecksums: true
		}
	}
}
