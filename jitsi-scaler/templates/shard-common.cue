package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#ShardCommonConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	#shardName: string
	#shard:     #JitsiShardConfig

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-\(#shardName)-common"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/part-of": #shardName
		}
	}
	data: {
		S6_YES_I_WANT_A_WORLD_WRITABLE_RUN_BECAUSE_KUBERNETES: "1"
		ENABLE_AUTH:                                           "\(#shard.enableAuth)"
		ENABLE_GUESTS:                                         "\(#shard.enableGuests)"
		if #shard.publicURL != "" {
			PUBLIC_URL: #shard.publicURL
		}
		if #shard.publicURL == "" {
			if #config.haproxy.gateway.enabled && #config.haproxy.gateway.tls.enabled {
				PUBLIC_URL: "https://\(#config.haproxy.gateway.hostnames[0])"
			}
			if !(#config.haproxy.gateway.enabled && #config.haproxy.gateway.tls.enabled) {
				PUBLIC_URL: "http://\(#config.haproxy.gateway.hostnames[0])"
			}
		}
		TZ:          #shard.tz
		XMPP_DOMAIN: #shard.xmpp.domain
		if #shard.xmpp.mucDomain != "" {
			XMPP_MUC_DOMAIN: #shard.xmpp.mucDomain
		}
		if #shard.xmpp.mucDomain == "" {
			XMPP_MUC_DOMAIN: "muc.\(#shard.xmpp.domain)"
		}
		if #shard.xmpp.authDomain != "" {
			XMPP_AUTH_DOMAIN: #shard.xmpp.authDomain
		}
		if #shard.xmpp.authDomain == "" {
			XMPP_AUTH_DOMAIN: "auth.\(#shard.xmpp.domain)"
		}
		if #shard.xmpp.guestDomain != "" {
			XMPP_GUEST_DOMAIN: #shard.xmpp.guestDomain
		}
		if #shard.xmpp.guestDomain == "" {
			XMPP_GUEST_DOMAIN: "guest.\(#shard.xmpp.domain)"
		}
		if #shard.xmpp.hiddenDomain != "" {
			XMPP_HIDDEN_DOMAIN: #shard.xmpp.hiddenDomain
		}
		if #shard.xmpp.hiddenDomain == "" {
			XMPP_HIDDEN_DOMAIN: "hidden.\(#shard.xmpp.domain)"
		}
		if #shard.xmpp.internalMucDomain != "" {
			XMPP_INTERNAL_MUC_DOMAIN: #shard.xmpp.internalMucDomain
		}
		if #shard.xmpp.internalMucDomain == "" {
			XMPP_INTERNAL_MUC_DOMAIN: "internal-muc.\(#shard.xmpp.domain)"
		}
		ENABLE_XMPP_WEBSOCKET: "\(#shard.websockets.xmpp.enabled)"
		if #shard.octo.enabled {
			ENABLE_OCTO:           "true"
			DEPLOYMENTINFO_REGION: "all"
		}
		for k, v in #shard.extraCommonEnvs {
			"\(k)": v
		}
	}
}
