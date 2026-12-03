// SPDX-License-Identifier: Apache-2.0

package templates

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"

	appsv1 "k8s.io/api/apps/v1"
	corev1 "k8s.io/api/core/v1"
)

#Deployment: appsv1.#Deployment & {
	#config: #Config

	apiVersion: "apps/v1"
	kind:       "Deployment"
	metadata: {
		name:      #config._fullname
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	spec: appsv1.#DeploymentSpec & {
		replicas: #config.replicaCount
		strategy: type:        "Recreate"
		selector: matchLabels: #config.selector.labels
		template: {
			metadata: {
				labels: #config.selector.labels & #config.podLabels
				annotations: {
					"checksum/metrics":   hex.Encode(sha256.Sum256(_metricsProxyScript))
					"checksum/bootstrap": hex.Encode(sha256.Sum256(json.Marshal(#config.bootstrap) + _bootstrapScript))
					#config.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				serviceAccountName:            #config._saName
				automountServiceAccountToken:  #config.serviceAccount.automountServiceAccountToken
				securityContext:               #config.podSecurityContext
				terminationGracePeriodSeconds: #config.terminationGracePeriodSeconds
				if #config.server.publicUrl == "" {
					hostAliases: [
						{
							ip: "127.0.0.1"
							hostnames: ["\(#config._fullname).\(#config.metadata.namespace).svc"]
						},
					]
				}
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
					if #config._autoGenerateTLS {
						{
							name:            "tls-init"
							image:           #config.server.tls.initImage.reference
							imagePullPolicy: #config.server.tls.initImage.pullPolicy
							command: [
								"/bin/sh",
								"-ec",
								"""
								umask 077
								TLS_DIR=/workspace/config/tls
								mkdir -p "$TLS_DIR"
								if [ ! -s "$TLS_DIR/tls.crt" ] || [ ! -s "$TLS_DIR/tls.key" ] || [ ! -s "$TLS_DIR/ca.crt" ]; then
								  cat > /tmp/openssl-ext.cnf <<'EOF'
								basicConstraints=CA:FALSE
								keyUsage=digitalSignature,keyEncipherment
								extendedKeyUsage=serverAuth
								subjectAltName=DNS:\(#config._publicHostname),DNS:\(#config._fullname),DNS:\(#config._fullname).\(#config.metadata.namespace).svc
								EOF
								  openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=\(#config._fullname)-private-ca" -keyout "$TLS_DIR/ca.key" -out "$TLS_DIR/ca.crt"
								  openssl req -newkey rsa:2048 -nodes -subj "/CN=\(#config._publicHostname)" -keyout "$TLS_DIR/tls.key" -out /tmp/server.csr
								  openssl x509 -req -in /tmp/server.csr -CA "$TLS_DIR/ca.crt" -CAkey "$TLS_DIR/ca.key" -CAcreateserial -CAserial /tmp/ca.srl -out "$TLS_DIR/tls.crt" -days 365 -extfile /tmp/openssl-ext.cnf
								  rm -f /tmp/server.csr /tmp/ca.srl /tmp/openssl-ext.cnf
								fi
								cp "$TLS_DIR/ca.crt" /tls/ca.crt
								cp "$TLS_DIR/tls.crt" /tls/tls.crt
								cp "$TLS_DIR/tls.key" /tls/tls.key
								""",
							]
							securityContext: #config.securityContext
							resources: {
								requests: {
									cpu:    "50m"
									memory: "64Mi"
								}
								limits: {
									cpu:    "200m"
									memory: "128Mi"
								}
							}
							volumeMounts: [
								{name: "workspace", mountPath: "/workspace"},
								{name: "tls", mountPath: "/tls"},
								{name: "tmp", mountPath: "/tmp"},
							]
						}
					},
					{
						name:            "bootstrap"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						command: ["/bin/sh", "/bootstrap-script/bootstrap.sh"]
						securityContext: #config.securityContext
						resources:       #config.resources
						env: [
							for e in #config._nativeEnv {e},
							if #config.metrics.enabled {
								{
									name: "HELMFORGE_METRICS_TOKEN"
									valueFrom: secretKeyRef: {
										name: #config._metricsSecretName
										key:  #config.metrics.tokenKey
									}
								}
							},
						]
						volumeMounts: [
							{name: "workspace", mountPath: "/workspace"},
							{name: "tmp", mountPath: "/tmp"},
							{name: "runtime-trust", mountPath: "/runtime-trust"},
							if #config.server.tls.enabled {
								{name: "tls", mountPath: "/tls", readOnly: true}
							},
							if #config.server.trustedCaSecret != "" {
								{name: "trusted-ca", mountPath: "/trusted-ca", readOnly: true}
							},
							{name: "bootstrap-script", mountPath: "/bootstrap-script", readOnly: true},
							{name: "bootstrap-auth", mountPath: "/bootstrap-auth", readOnly: true},
						]
					},
				]
				containers: [
					{
						name:            "opencloud"
						image:           #config.image.reference
						imagePullPolicy: #config.image.pullPolicy
						securityContext: #config.securityContext
						ports: [
							{
								name:          "http"
								containerPort: #config.server.port
							},
						]
						env: [
							for e in #config._nativeEnv {e},
							if #config.metrics.enabled {
								{
									name: "PROXY_DEBUG_TOKEN"
									valueFrom: secretKeyRef: {
										name: #config._metricsSecretName
										key:  #config.metrics.tokenKey
									}
								}
							},
						]
						resources: #config.resources
						if #config.probes.startup.enabled {
							startupProbe: {
								exec: command: ["curl", "--fail", "--silent", "--show-error", "--max-time", "4", "http://127.0.0.1:9205/healthz"]
								failureThreshold: #config.probes.startup.failureThreshold
								periodSeconds:    #config.probes.startup.periodSeconds
								timeoutSeconds:   #config.probes.startup.timeoutSeconds
							}
						}
						if #config.probes.readiness.enabled {
							readinessProbe: {
								exec: command: ["curl", "--fail", "--silent", "--show-error", "--max-time", "4", "http://127.0.0.1:9205/readyz"]
								failureThreshold: #config.probes.readiness.failureThreshold
								periodSeconds:    #config.probes.readiness.periodSeconds
								timeoutSeconds:   #config.probes.readiness.timeoutSeconds
							}
						}
						if #config.probes.liveness.enabled {
							livenessProbe: {
								exec: command: ["curl", "--fail", "--silent", "--show-error", "--max-time", "4", "http://127.0.0.1:9205/healthz"]
								failureThreshold: #config.probes.liveness.failureThreshold
								periodSeconds:    #config.probes.liveness.periodSeconds
								timeoutSeconds:   #config.probes.liveness.timeoutSeconds
							}
						}
						volumeMounts: #config._opencloudMounts
					},
					if #config.metrics.enabled {
						{
							name:            "metrics"
							image:           #config.metrics.image.reference
							imagePullPolicy: #config.metrics.image.pullPolicy
							command: ["node", "/metrics-script/metrics-proxy.mjs"]
							env: [{name: "PORT", value: "\(#config.metrics.port)"}]
							ports: [{name: "metrics", containerPort: #config.metrics.port}]
							securityContext: #config.securityContext
							resources:       #config.metrics.resources
							readinessProbe: {
								tcpSocket: port: "metrics"
								periodSeconds: 5
							}
							livenessProbe: {
								tcpSocket: port: "metrics"
								periodSeconds: 10
							}
							volumeMounts: [{name: "metrics-script", mountPath: "/metrics-script", readOnly: true}]
						}
					},
				]
				volumes: [
					if #config.metrics.enabled {
						{
							name: "metrics-script"
							configMap: name: #config._metricsResourceName
						}
					},
					{
						name: "runtime-trust"
						emptyDir: sizeLimit: "8Mi"
					},
					if #config.server.tls.enabled {
						{
							name: "tls"
							if #config._autoGenerateTLS {
								emptyDir: sizeLimit: "8Mi"
							}
							if !#config._autoGenerateTLS {
								secret: {
									secretName:  #config._tlsSecretName
									defaultMode: 288
								}
							}
						}
					},
					{
						name: "workspace"
						if #config.persistence.enabled {
							persistentVolumeClaim: claimName: #config._claimName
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
						name: "bootstrap-auth"
						secret: {
							secretName:  #config._bootstrapSecretName
							defaultMode: 288
							items: [{key: #config.bootstrap.passwordKey, path: "password"}]
						}
					},
					{
						name: "bootstrap-script"
						configMap: name: #config._bootstrapConfigMapName
					},
					if #config.server.trustedCaSecret != "" {
						{
							name: "trusted-ca"
							secret: {
								secretName:  #config.server.trustedCaSecret
								defaultMode: 288
								items: [{key: #config.server.trustedCaKey, path: "ca.crt"}]
							}
						}
					},
				]
				if len(#config.nodeSelector) > 0 {
					nodeSelector: #config.nodeSelector
				}
				if len(#config.tolerations) > 0 {
					tolerations: #config.tolerations
				}
				if #config.affinity != _|_ {
					affinity: #config.affinity
				}
			}
		}
	}
}
