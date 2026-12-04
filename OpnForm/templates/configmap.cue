package templates

import (
	corev1 "k8s.io/api/core/v1"
)

#NginxConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata:   #config.components.nginxConfig
	data: {
		"default.conf.template": """
			map $request_uri $api_uri {
			    ~^/api(/.*$) $1;
			    default $request_uri;
			}

			server {
			    listen 80;
			    server_name _;
			    root /usr/share/nginx/html/public;
			    client_max_body_size 64m;

			    # Resolve Kubernetes Service DNS dynamically at request time (populated by 15-local-resolvers.envsh)
			    resolver ${NGINX_LOCAL_RESOLVERS} valid=10s ipv6=off;

			    access_log /dev/stdout;
			    error_log /dev/stderr error;

			    index index.html index.htm index.php;

			    location = /nginx-health {
			        access_log off;
			        default_type text/plain;
			        return 200 "ok\\n";
			    }

			    location / {
			        set $ui_upstream "\(#config.components.ui.name).\(#config.metadata.namespace).svc.cluster.local:3000";
			        proxy_http_version 1.1;
			        proxy_pass http://$ui_upstream;
			        proxy_set_header Host $http_host;
			        proxy_set_header X-Real-IP $remote_addr;
			        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
			        proxy_set_header X-Forwarded-Host $http_host;
			        proxy_set_header X-Forwarded-Port $server_port;
			        proxy_set_header X-Forwarded-Proto $scheme;
			        proxy_set_header Upgrade $http_upgrade;
			        proxy_set_header Connection "Upgrade";
			    }

			    location ^~ /api/_nuxt_icon/ {
			        set $ui_upstream "\(#config.components.ui.name).\(#config.metadata.namespace).svc.cluster.local:3000";
			        proxy_http_version 1.1;
			        proxy_pass http://$ui_upstream;
			        proxy_set_header Host $http_host;
			        proxy_set_header X-Real-IP $remote_addr;
			        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
			        proxy_set_header X-Forwarded-Host $http_host;
			        proxy_set_header X-Forwarded-Port $server_port;
			        proxy_set_header X-Forwarded-Proto $scheme;
			        proxy_set_header Upgrade $http_upgrade;
			        proxy_set_header Connection "Upgrade";
			    }

			    location ~/(api|open|local\\/temp|forms\\/assets)/ {
			        set $original_uri $uri;
			        try_files $uri $uri/ /index.php$is_args$args;
			    }

			    location ~ \\.php$ {
			        set $api_upstream "\(#config.components.api.name).\(#config.metadata.namespace).svc.cluster.local:9000";
			        fastcgi_split_path_info ^(.+\\.php)(/.+)$;
			        fastcgi_pass $api_upstream;
			        fastcgi_index index.php;
			        include fastcgi_params;
			        fastcgi_param SCRIPT_FILENAME $document_root/index.php;
			        fastcgi_param REQUEST_URI $api_uri;
			        fastcgi_param HTTP_X_FORWARDED_FOR $proxy_add_x_forwarded_for;
			        fastcgi_param HTTP_X_FORWARDED_HOST $http_x_forwarded_host;
			        fastcgi_param HTTP_X_FORWARDED_PORT $http_x_forwarded_port;
			        fastcgi_param HTTP_X_FORWARDED_PROTO $http_x_forwarded_proto;
			    }

			    location ~ ^/\\.well-known/(oauth-authorization-server|oauth-protected-resource(/mcp)?)$ {
			        rewrite ^ /index.php last;
			    }

			    location ~ /\\. {
			        deny all;
			    }
			}
			"""
	}
}

#AppConfigMap: corev1.#ConfigMap & {
	#config:    #Config
	apiVersion: "v1"
	kind:       "ConfigMap"
	metadata:   #config.components.env

	let _dbHost = [
		if #config.postgresql.enabled { #config.components.db.name },
		if #config.postgresql.external.enabled { #config.postgresql.external.host },
		"",
	][0]

	let _dbPort = [
		if #config.postgresql.enabled { "5432" },
		if #config.postgresql.external.enabled { "\(#config.postgresql.external.port)" },
		"5432",
	][0]

	let _dbName = [
		if #config.postgresql.enabled { #config.postgresql.auth.database },
		if #config.postgresql.external.enabled { #config.postgresql.external.database },
		"opnform",
	][0]

	let _dbUser = [
		if #config.postgresql.enabled { #config.postgresql.auth.username },
		if #config.postgresql.external.enabled { #config.postgresql.external.username },
		"opnform",
	][0]

	let _redisHost = [
		if #config.redis.enabled { #config.components.redis.name },
		if #config.redis.external.enabled { #config.redis.external.host },
		"",
	][0]

	let _redisPort = [
		if #config.redis.enabled { "6379" },
		if #config.redis.external.enabled { "\(#config.redis.external.port)" },
		"6379",
	][0]

	// Core non-sensitive environment variables.
	// For the full list of optional OpnForm env vars (Stripe, OpenAI, OAuth, Captcha, MCP, etc.), see:
	// https://github.com/OpnForm/OpnForm/blob/main/api/.env.example
	// Pass additional variables via `opnform.extraEnv` or `opnform.extraEnvFrom`.
	data: {
		APP_NAME:                #config.opnform.appName
		APP_ENV:                 #config.opnform.appEnv
		APP_DEBUG:               "\(#config.opnform.appDebug)"
		APP_URL:                 #config.opnform.appUrl
		FRONT_URL:               #config.opnform.frontUrl
		NUXT_PUBLIC_APP_URL:     #config.opnform.frontUrl
		NUXT_PUBLIC_API_BASE:    #config.opnform.publicApiBase
		NUXT_PRIVATE_API_BASE:   "http://\(#config.components.nginx.name)/api"
		NUXT_PUBLIC_ENV:         #config.opnform.appEnv
		if #config.opnform.trustedProxies != "" {
			TRUSTED_PROXIES: #config.opnform.trustedProxies
		}

		DB_CONNECTION:           "pgsql"
		DB_HOST:                 _dbHost
		DB_PORT:                 _dbPort
		DB_DATABASE:             _dbName
		DB_USERNAME:             _dbUser

		REDIS_HOST:              _redisHost
		REDIS_PORT:              _redisPort
		CACHE_STORE:             "redis"
		QUEUE_CONNECTION:        "redis"
		SESSION_DRIVER:          "redis"

		PHP_MEMORY_LIMIT:        #config.api.php.memoryLimit
		PHP_MAX_EXECUTION_TIME:  #config.api.php.maxExecutionTime
		PHP_UPLOAD_MAX_FILESIZE: #config.api.php.uploadMaxFilesize
		PHP_POST_MAX_SIZE:       #config.api.php.postMaxSize

		if #config.objectStorage.provider == "s3" {
			FILESYSTEM_DISK:             "s3"
			AWS_BUCKET:                  #config.objectStorage.s3.bucket
			AWS_DEFAULT_REGION:          #config.objectStorage.s3.region
			AWS_ENDPOINT:                #config.objectStorage.s3.endpoint
			AWS_USE_PATH_STYLE_ENDPOINT: "\(#config.objectStorage.s3.forcePathStyle)"
		}
		if #config.objectStorage.provider != "s3" {
			FILESYSTEM_DISK: "local"
		}

		if #config.smtp.enabled {
			MAIL_MAILER:       "smtp"
			MAIL_HOST:         #config.smtp.host
			MAIL_PORT:         "\(#config.smtp.port)"
			MAIL_ENCRYPTION:   #config.smtp.encryption
			MAIL_FROM_ADDRESS: #config.smtp.fromAddress
			MAIL_FROM_NAME:    #config.smtp.fromName
		}
	}
}
