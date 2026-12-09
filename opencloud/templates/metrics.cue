@extern(embed)

package templates

import (
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

_metricsProxyScript: string @embed(file="metrics-proxy.mjs", type=text)

#MetricsConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      #config._metricsResourceName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	data: {
		"metrics-proxy.mjs": _metricsProxyScript
	}
}

// #MetricsSecret mirrors templates/metrics-config.yaml (Secret).
#MetricsSecret: corev1.#Secret & {
	#config: #Config

	_token: [
		if #config.metrics.token != "" {#config.metrics.token},
		"ChangeMeMetricsToken123!",
	][0]

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      #config._metricsSecretName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		annotations: {
			for k, v in #config.commonAnnotations if k != "action.timoni.sh/prune" && k != "action.timoni.sh/one-off" {(k): v}
			timoniv1.Action.Keep
			timoniv1.Action.Oneoff
		}
	}
	type: "Opaque"
	stringData: {
		(#config.metrics.tokenKey): _token
	}
}

// #MetricsService mirrors templates/metrics.yaml (Service).
#MetricsService: corev1.#Service & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Service"
	metadata: {
		name:      #config._metricsResourceName
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	spec: corev1.#ServiceSpec & {
		if #config.service.ipFamilyPolicy != "" {
			ipFamilyPolicy: #config.service.ipFamilyPolicy
		}
		if len(#config.service.ipFamilies) > 0 {
			ipFamilies: #config.service.ipFamilies
		}
		ports: [
			{
				name:       "metrics"
				port:       #config.metrics.port
				targetPort: "metrics"
			},
		]
		selector: #config.selector.labels
	}
}

#ServiceMonitor: {
	#config: #Config

	apiVersion: "monitoring.coreos.com/v1"
	kind:       "ServiceMonitor"
	metadata: {
		name:      #config._fullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.metadata.labels if #config.metrics.serviceMonitor.labels[k] == _|_ {(k): v}
			#config.metrics.serviceMonitor.labels
		}
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	spec: {
		selector: matchLabels: #config.selector.labels
		endpoints: [
			{
				port:          "metrics"
				path:          "/metrics"
				interval:      #config.metrics.serviceMonitor.interval
				scrapeTimeout: #config.metrics.serviceMonitor.scrapeTimeout
				authorization: {
					type: "Bearer"
					credentials: {
						name: #config._metricsSecretName
						key:  #config.metrics.tokenKey
					}
				}
			},
		]
	}
}

#PrometheusRule: {
	#config: #Config

	apiVersion: "monitoring.coreos.com/v1"
	kind:       "PrometheusRule"
	metadata: {
		name:      #config._fullname
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.metadata.labels if #config.metrics.prometheusRule.labels[k] == _|_ {(k): v}
			#config.metrics.prometheusRule.labels
		}
		if len(#config.commonAnnotations) > 0 {
			annotations: #config.commonAnnotations
		}
	}
	spec: {
		groups: [
			{
				name: "\(#config._fullname).native"
				rules: [
					{
						alert: "OpenCloudMetricsUnavailable"
						expr:  "up{namespace=\"\(#config.metadata.namespace)\",service=\"\(#config._metricsResourceName)\"} == 0"
						for:   "5m"
						labels: severity:     "warning"
						annotations: summary: "OpenCloud native metrics target is unavailable"
					},
					for r in #config.metrics.prometheusRule.additionalRules {r},
				]
			},
		]
	}
}
