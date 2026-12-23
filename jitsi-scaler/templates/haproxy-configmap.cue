package templates

import (
	"list"
	"strings"
	corev1 "k8s.io/api/core/v1"
)

#HAProxyConfigMap: corev1.#ConfigMap & {
	#config: #Config

	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata: {
		name:      "\(#config.metadata.name)-haproxy"
		namespace: #config.metadata.namespace
		labels: #config.metadata.labels & {
			"app.kubernetes.io/component": "haproxy"
		}
	}
	data: {
		"haproxy.cfg": """
			global
			    log stdout format raw local0 info
			    maxconn 10000

			defaults
			    log             global
			    mode            http
			    option          httplog
			    option          dontlognull
			    timeout connect 5s
			    timeout client  50s
			    timeout server  50s
			    timeout tunnel  3600s

			peers mypeers
			    # podManagementPolicy is set as Parallel for haproxy statefulsets to
			    # make their services available at the initial stage. Peers expects all
			    # services to be available to allow HAProxy to start.
			\(strings.Join([
				for i in list.Range(0, #config.haproxy.replicaCount, 1) {
				"    peer \(#config.metadata.name)-haproxy-\(i) \(#config.metadata.name)-haproxy-\(i).\(#config.metadata.name)-haproxy-peers:\(#config.haproxy.servicePeers.port)"
			},
		], "\n"))

			frontend jitsi-frontend
			    bind *:\(#config.haproxy.service.port)
			    option forwardfor
			    option http-keep-alive

			    default_backend jitsi_backend

			backend jitsi_backend
			    balance roundrobin
			    option httpchk
			    http-check expect status 200-399,405
			    http-reuse safe

			    # jitsi and excalidraw use room as querystring in their websockets.
			    # etherpad uses padId as querystring in its websockets.
			    # room in path is not important since it is only exist for static files.
			    acl has_room url_param(room) -m found
			    acl has_pad  url_param(padId) -m found

			    stick-table type string len 128 size 100k expire 24h peers mypeers
			    stick on url_param(room) if has_room
			    stick on url_param(padId) if !has_room has_pad

			    default-server init-addr last,libc,none

			\(strings.Join([
			if #config.shard0.enabled {"    server shard0 \(#config.metadata.name)-shard0-web:\(#config.haproxy.backend.port) check"},
			if #config.shard1.enabled {"    server shard1 \(#config.metadata.name)-shard1-web:\(#config.haproxy.backend.port) check"},
			if #config.shard2.enabled {"    server shard2 \(#config.metadata.name)-shard2-web:\(#config.haproxy.backend.port) check"},
			if #config.shard3.enabled {"    server shard3 \(#config.metadata.name)-shard3-web:\(#config.haproxy.backend.port) check"},
			if #config.shard4.enabled {"    server shard4 \(#config.metadata.name)-shard4-web:\(#config.haproxy.backend.port) check"},
			if #config.shard5.enabled {"    server shard5 \(#config.metadata.name)-shard5-web:\(#config.haproxy.backend.port) check"},
			if #config.shard6.enabled {"    server shard6 \(#config.metadata.name)-shard6-web:\(#config.haproxy.backend.port) check"},
			if #config.shard7.enabled {"    server shard7 \(#config.metadata.name)-shard7-web:\(#config.haproxy.backend.port) check"},
			if #config.shard8.enabled {"    server shard8 \(#config.metadata.name)-shard8-web:\(#config.haproxy.backend.port) check"},
			if #config.shard9.enabled {"    server shard9 \(#config.metadata.name)-shard9-web:\(#config.haproxy.backend.port) check"},
		], "\n"))

			"""
		for k, v in #config.haproxy.extraEnvs {
			"\(k)": v
		}
	}
}
