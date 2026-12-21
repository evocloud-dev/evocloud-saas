package templates

import (
	corev1 "k8s.io/api/core/v1"
	rbacv1 "k8s.io/api/rbac/v1"
)

#ServiceAccount: corev1.#ServiceAccount & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ServiceAccount"
	metadata: {
		if #config.serviceAccount.fullnameOverride != "" {
			name: #config.serviceAccount.fullnameOverride
		}
		if #config.serviceAccount.fullnameOverride == "" {
			name: #config.metadata.name
		}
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
		if #config.metadata.annotations != _|_ || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.serviceAccount.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
}

#Role: rbacv1.#Role & {
	#config: #Config

	apiVersion: "rbac.authorization.k8s.io/v1"
	kind:       "Role"
	metadata: {
		if #config.serviceAccount.fullnameOverride != "" {
			name: #config.serviceAccount.fullnameOverride
		}
		if #config.serviceAccount.fullnameOverride == "" {
			name: #config.metadata.name
		}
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
		if #config.metadata.annotations != _|_ || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.serviceAccount.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	rules: [
		{
			apiGroups: [""]
			resources: ["secrets", "services", "configmaps"]
			verbs: ["get", "create", "delete", "list", "patch"]
		},
		{
			apiGroups: ["extensions", "apps"]
			resources: ["deployments"]
			verbs: ["get", "create", "delete", "list", "patch"]
		},
		{
			apiGroups: ["extensions", "networking.k8s.io"]
			resources: ["ingresses"]
			verbs: ["get", "create", "delete", "list", "patch"]
		},
		{
			apiGroups: ["traefik.containo.us", "traefik.io"]
			resources: ["middlewares"]
			verbs: ["get", "create", "delete", "list", "patch"]
		},
		{
			apiGroups: ["gateway.networking.k8s.io"]
			resources: ["httproutes"]
			verbs: ["get", "create", "delete", "list", "patch"]
		},
		{
			apiGroups: ["monitoring.coreos.com"]
			resources: ["servicemonitors"]
			verbs: ["get", "create", "delete", "list", "patch"]
		},
		{
			apiGroups: ["apiextensions.k8s.io"]
			resources: ["customresourcedefinitions"]
			verbs: ["list"]
		},
	]
}

#RoleBinding: rbacv1.#RoleBinding & {
	#config: #Config

	apiVersion: "rbac.authorization.k8s.io/v1"
	kind:       "RoleBinding"
	metadata: {
		if #config.serviceAccount.fullnameOverride != "" {
			name: #config.serviceAccount.fullnameOverride
		}
		if #config.serviceAccount.fullnameOverride == "" {
			name: #config.metadata.name
		}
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
		if #config.metadata.annotations != _|_ || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.serviceAccount.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	roleRef: {
		apiGroup: "rbac.authorization.k8s.io"
		kind:     "Role"
		if #config.serviceAccount.fullnameOverride != "" {
			name: #config.serviceAccount.fullnameOverride
		}
		if #config.serviceAccount.fullnameOverride == "" {
			name: #config.metadata.name
		}
	}
	subjects: [{
		kind: "ServiceAccount"
		if #config.serviceAccount.fullnameOverride != "" {
			name: #config.serviceAccount.fullnameOverride
		}
		if #config.serviceAccount.fullnameOverride == "" {
			name: #config.metadata.name
		}
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
	}]
}

#ClusterRole: rbacv1.#ClusterRole & {
	#config: #Config

	apiVersion: "rbac.authorization.k8s.io/v1"
	kind:       "ClusterRole"
	metadata: {
		if #config.serviceAccount.fullnameOverride != "" && #config.global.namespaceOverride != "" {
			name: "\(#config.serviceAccount.fullnameOverride)-\(#config.global.namespaceOverride)"
		}
		if #config.serviceAccount.fullnameOverride != "" && #config.global.namespaceOverride == "" {
			name: "\(#config.serviceAccount.fullnameOverride)-\(#config.metadata.namespace)"
		}
		if #config.serviceAccount.fullnameOverride == "" && #config.global.namespaceOverride != "" {
			name: "\(#config.metadata.name)-\(#config.global.namespaceOverride)"
		}
		if #config.serviceAccount.fullnameOverride == "" && #config.global.namespaceOverride == "" {
			name: "\(#config.metadata.name)-\(#config.metadata.namespace)"
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/part-of": "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.serviceAccount.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	rules: [{
		apiGroups: ["apiextensions.k8s.io"]
		resources: ["customresourcedefinitions"]
		verbs: ["list"]
	}]
}

#ClusterRoleBinding: rbacv1.#ClusterRoleBinding & {
	#config: #Config

	apiVersion: "rbac.authorization.k8s.io/v1"
	kind:       "ClusterRoleBinding"
	metadata: {
		if #config.serviceAccount.fullnameOverride != "" && #config.global.namespaceOverride != "" {
			name: "\(#config.serviceAccount.fullnameOverride)-\(#config.global.namespaceOverride)"
		}
		if #config.serviceAccount.fullnameOverride != "" && #config.global.namespaceOverride == "" {
			name: "\(#config.serviceAccount.fullnameOverride)-\(#config.metadata.namespace)"
		}
		if #config.serviceAccount.fullnameOverride == "" && #config.global.namespaceOverride != "" {
			name: "\(#config.metadata.name)-\(#config.global.namespaceOverride)"
		}
		if #config.serviceAccount.fullnameOverride == "" && #config.global.namespaceOverride == "" {
			name: "\(#config.metadata.name)-\(#config.metadata.namespace)"
		}
		labels: #config.metadata.labels & {
			"app.kubernetes.io/part-of": "authentik"
			for k, v in #config.global.additionalLabels {
				(k): v
			}
		}
		if #config.metadata.annotations != _|_ || len(#config.serviceAccount.annotations) > 0 {
			annotations: {
				if #config.metadata.annotations != _|_ {
					for k, v in #config.metadata.annotations if #config.serviceAccount.annotations[k] == _|_ {
						(k): v
					}
				}
				for k, v in #config.serviceAccount.annotations {
					(k): v
				}
			}
		}
	}
	roleRef: {
		apiGroup: "rbac.authorization.k8s.io"
		kind:     "ClusterRole"
		if #config.serviceAccount.fullnameOverride != "" && #config.global.namespaceOverride != "" {
			name: "\(#config.serviceAccount.fullnameOverride)-\(#config.global.namespaceOverride)"
		}
		if #config.serviceAccount.fullnameOverride != "" && #config.global.namespaceOverride == "" {
			name: "\(#config.serviceAccount.fullnameOverride)-\(#config.metadata.namespace)"
		}
		if #config.serviceAccount.fullnameOverride == "" && #config.global.namespaceOverride != "" {
			name: "\(#config.metadata.name)-\(#config.global.namespaceOverride)"
		}
		if #config.serviceAccount.fullnameOverride == "" && #config.global.namespaceOverride == "" {
			name: "\(#config.metadata.name)-\(#config.metadata.namespace)"
		}
	}
	subjects: [{
		kind: "ServiceAccount"
		if #config.serviceAccount.fullnameOverride != "" {
			name: #config.serviceAccount.fullnameOverride
		}
		if #config.serviceAccount.fullnameOverride == "" {
			name: #config.metadata.name
		}
		if #config.global.namespaceOverride != "" {
			namespace: #config.global.namespaceOverride
		}
		if #config.global.namespaceOverride == "" {
			namespace: #config.metadata.namespace
		}
	}]
}

#ServiceAccountSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		if #config.serviceAccount.fullnameOverride != "" {
			name: #config.serviceAccount.fullnameOverride
		}
		if #config.serviceAccount.fullnameOverride == "" {
			name: #config.metadata.name
		}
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
		annotations: {
			for k, v in #config.serviceAccount.annotations if k != "kubernetes.io/service-account.name" {
				(k): v
			}
			if #config.serviceAccount.fullnameOverride != "" {
				"kubernetes.io/service-account.name": #config.serviceAccount.fullnameOverride
			}
			if #config.serviceAccount.fullnameOverride == "" {
				"kubernetes.io/service-account.name": #config.metadata.name
			}
		}
	}
	type: "kubernetes.io/service-account-token"
}
