// SPDX-License-Identifier: Apache-2.0
package templates

import (
	"list"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config:           #Config
	#bootstrapCMName?: string

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      #config.#fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if #config.metadata.annotations != _|_ {
			annotations: #config.metadata.annotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.replicaCount
		strategy: type: "Recreate"
		selector: matchLabels: #config.selector.labels
		template: {
			metadata: {
				labels: {
					for k, v in #config.selector.labels { "\(k)": v }
					for k, v in #config.podLabels { "\(k)": v }
				}
				if len(#config.podAnnotations) > 0 {
					annotations: #config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:            #config.#serviceAccountName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				if #config.priorityClassName != "" {
					priorityClassName: #config.priorityClassName
				}
				if len(#config.topologySpreadConstraints) > 0 {
					topologySpreadConstraints: #config.topologySpreadConstraints
				}
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				initContainers: [
					if #config.bootstrap.enabled {
						{
							name:            "bootstrap"
							image:           #config.image.reference
							imagePullPolicy: #config.image.pullPolicy
							command: ["node", "/bootstrap-script/bootstrap.mjs"]
							securityContext: #config.securityContext
							resources:       #config.resources
							env: list.Concat([
								#config.#nativeEnv,
								[
									{name: "BOOTSTRAP_EMAIL", value: #config.bootstrap.email},
									{name: "BOOTSTRAP_NAME", value: #config.bootstrap.name},
								],
							])
							if len(#config.envFrom) > 0 {
								envFrom: #config.envFrom
							}
							volumeMounts: list.Concat([
								#config.#mounts,
								[
									{name: "bootstrap-script", mountPath: "/bootstrap-script", readOnly: true},
									{name: "bootstrap-auth", mountPath: "/bootstrap-auth", readOnly: true},
								],
							])
						}
					},
					if !#config.bootstrap.enabled {
						{
							name:            "runtime-directories"
							image:           #config.image.reference
							imagePullPolicy: #config.image.pullPolicy
							command: ["node", "-e"]
							args: ["require(\"node:fs\").mkdirSync(\"/app/app-data/db\", {recursive: true})"]
							securityContext: #config.securityContext
							resources: {
								requests: {
									cpu:    "50m"
									memory: "32Mi"
								}
								limits: {
									cpu:    "500m"
									memory: "64Mi"
								}
							}
							volumeMounts: #config.#mounts
						}
					},
				]
				containers: [
					{
						name:            "papra"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						securityContext: #config.securityContext
						ports: [
							{
								name:          "http"
								containerPort: #config.server.port
							},
						]
						env: #config.#nativeEnv
						if len(#config.envFrom) > 0 {
							envFrom: #config.envFrom
						}
						resources: #config.resources
						if #config.probes.startup.enabled {
							startupProbe: {
								httpGet: {
									path: #config.probes.startup.path
									port: "http"
								}
								failureThreshold: #config.probes.startup.failureThreshold
								periodSeconds:    #config.probes.startup.periodSeconds
								timeoutSeconds:   #config.probes.startup.timeoutSeconds
							}
						}
						if #config.probes.readiness.enabled {
							readinessProbe: {
								httpGet: {
									path: #config.probes.readiness.path
									port: "http"
								}
								failureThreshold: #config.probes.readiness.failureThreshold
								periodSeconds:    #config.probes.readiness.periodSeconds
								timeoutSeconds:   #config.probes.readiness.timeoutSeconds
							}
						}
						if #config.probes.liveness.enabled {
							livenessProbe: {
								httpGet: {
									path: #config.probes.liveness.path
									port: "http"
								}
								failureThreshold: #config.probes.liveness.failureThreshold
								periodSeconds:    #config.probes.liveness.periodSeconds
								timeoutSeconds:   #config.probes.liveness.timeoutSeconds
							}
						}
						volumeMounts: #config.#mounts
					},
				]
				volumes: [
					{
						name: "workspace"
						if #config.persistence.enabled {
							persistentVolumeClaim: claimName: #config.#claimName
						}
						if !#config.persistence.enabled {
							emptyDir: {}
						}
					},
					{
						name: "tmp"
						emptyDir: sizeLimit: #config.runtime.temporarySize
					},
					{
						name: "home"
						emptyDir: sizeLimit: #config.runtime.homeSize
					},
					if #config.server.trustedCaSecret != "" {
						{
							name: "trusted-ca"
							secret: {
								secretName:  #config.server.trustedCaSecret
								defaultMode: 288
								items: [{
									key:  #config.server.trustedCaKey
									path: "ca.crt"
								}]
							}
						}
					},
					if #config.bootstrap.enabled {
						{
							name: "bootstrap-script"
							configMap: name: #bootstrapCMName
						}
					},
					if #config.bootstrap.enabled {
						{
							name: "bootstrap-auth"
							secret: {
								secretName:  #config.#bootstrapSecretName
								defaultMode: 288
								items: [{
									key:  #config.bootstrap.passwordKey
									path: "password"
								}]
							}
						}
					},
				]
				nodeSelector: #config.nodeSelector
				tolerations:  #config.tolerations
				affinity:     #config.affinity
			}
		}
	}
}
