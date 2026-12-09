@if(debug)

package main

// Values used by debug_tool.cue.
// Debug example 'cue cmd -t debug -t name=rustdesk -t namespace=rustdesk -t mv=1.0.2 -t kv=1.31.0 build'.
values: {
	image: {
		repository: "docker.io/rustdesk/rustdesk-server"
		tag:        "1.1.16"
		digest:     ""
	}
	server: {
		relayServers: ["relay.example.com:21117"]
		alwaysUseRelay: false
	}
	websocket: {
		enabled: true
	}
	gatewayAPI: {
		enabled: true
		httpRoutes: [
			{
				name:      "id"
				component: "hbbs"
				hostnames: ["id.example.com"]
			},
			{
				name:      "relay"
				component: "hbbr"
				hostnames: ["relay.example.com"]
			},
		]
	}
}
