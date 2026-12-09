// SPDX-License-Identifier: Apache-2.0

package templates

import (
	batchv1 "k8s.io/api/batch/v1"
	corev1 "k8s.io/api/core/v1"
	timoniv1 "timoni.sh/core/v1alpha1"
)

#BootstrapJob: batchv1.#Job & {
	#config: #Config

	apiVersion: "batch/v1"
	kind:       "Job"
	metadata: {
		name:      "\(#config.#fullname)-bootstrap"
		namespace: #config.metadata.namespace
		labels: {
			for k, v in #config.#labels {
				(k): v
			}
			"app.kubernetes.io/component": "bootstrap"
		}
		annotations: {
			for k, v in #config.#commonAnnotations if timoniv1.Action.Force[k] == _|_ {
				(k): v
			}
			for k, v in timoniv1.Action.Force {
				(k): v
			}
		}
	}
	spec: batchv1.#JobSpec & {
		backoffLimit:            #config.bootstrap.backoffLimit
		activeDeadlineSeconds:   #config.bootstrap.activeDeadlineSeconds
		ttlSecondsAfterFinished: #config.bootstrap.ttlSecondsAfterFinished
		template: {
			metadata: {
				labels: {
					for k, v in #config.#selectorLabels {
						(k): v
					}
					"app.kubernetes.io/component": "bootstrap"
				}
				if len(#config.bootstrap.podAnnotations) > 0 {
					annotations: #config.bootstrap.podAnnotations
				}
			}
			spec: corev1.#PodSpec & {
				restartPolicy: "Never"
				serviceAccountName:           #config.#serviceAccountName
				automountServiceAccountToken: #config.serviceAccount.automountServiceAccountToken
				if len(#config.imagePullSecrets) > 0 {
					imagePullSecrets: #config.imagePullSecrets
				}
				if #config.bootstrap.preferWordPressPodNode && #config.persistence.enabled {
					affinity: podAffinity: requiredDuringSchedulingIgnoredDuringExecution: [
						{
							labelSelector: matchLabels: #config.#wordpressSelectorLabels
							topologyKey: "kubernetes.io/hostname"
						},
					]
				}
				containers: [
					{
						name:            "bootstrap"
						image:           #config.bootstrap.image.reference
						imagePullPolicy: #config.bootstrap.image.pullPolicy
						workingDir:      "/var/www/html"
						securityContext: #config.bootstrap.securityContext
						command: [
							"sh",
							"-ec",
							#"""
								wait_for_wordpress_files() {
								  for i in $(seq 1 60); do
								    if [ -f /var/www/html/wp-config.php ] && [ -d /var/www/html/wp-content ]; then
								      return 0
								    fi
								    echo "Waiting for WordPress files on the shared volume..."
								    sleep 2
								  done
								  echo "WordPress files were not initialized in time." >&2
								  return 1
								}

								wait_for_wordpress_files

								if wp core is-installed --path=/var/www/html >/dev/null 2>&1; then
								  if [ "$BOOTSTRAP_SKIP_IF_INSTALLED" = "true" ]; then
								    echo "WordPress is already installed; bootstrap skipped."
								    exit 0
								  fi
								  echo "WordPress is already installed and bootstrap.skipIfInstalled=false." >&2
								  exit 1
								fi

								if [ "$WORDPRESS_MULTISITE_ENABLED" = "true" ]; then
								  args=""
								  if [ "$WORDPRESS_MULTISITE_MODE" = "subdomain" ]; then
								    args="--subdomains"
								  fi
								  wp core multisite-install \
								    --path=/var/www/html \
								    --url="$BOOTSTRAP_SITE_URL" \
								    --title="$BOOTSTRAP_SITE_TITLE" \
								    --admin_user="$BOOTSTRAP_ADMIN_USER" \
								    --admin_password="$BOOTSTRAP_ADMIN_PASSWORD" \
								    --admin_email="$BOOTSTRAP_ADMIN_EMAIL" \
								    --skip-email \
								    $args
								else
								  wp core install \
								    --path=/var/www/html \
								    --url="$BOOTSTRAP_SITE_URL" \
								    --title="$BOOTSTRAP_SITE_TITLE" \
								    --admin_user="$BOOTSTRAP_ADMIN_USER" \
								    --admin_password="$BOOTSTRAP_ADMIN_PASSWORD" \
								    --admin_email="$BOOTSTRAP_ADMIN_EMAIL" \
								    --skip-email
								fi

								if [ -n "$BOOTSTRAP_LANGUAGE" ]; then
								  wp language core install "$BOOTSTRAP_LANGUAGE" --activate --path=/var/www/html
								fi

								if [ -n "$BOOTSTRAP_PERMALINK_STRUCTURE" ]; then
								  wp rewrite structure "$BOOTSTRAP_PERMALINK_STRUCTURE" --hard --path=/var/www/html
								fi
								"""#,
						]
						env: [
							{
								name:  "BOOTSTRAP_SITE_URL"
								value: #config.#bootstrapSiteUrl
							},
							{
								name:  "BOOTSTRAP_SITE_TITLE"
								value: #config.#bootstrapSiteTitle
							},
							{
								name:  "BOOTSTRAP_ADMIN_USER"
								value: #config.#bootstrapAdminUser
							},
							{
								name:  "BOOTSTRAP_ADMIN_EMAIL"
								value: #config.#bootstrapAdminEmail
							},
							{
								name:  "BOOTSTRAP_SKIP_IF_INSTALLED"
								value: "\(#config.bootstrap.skipIfInstalled)"
							},
							{
								name:  "BOOTSTRAP_LANGUAGE"
								value: #config.bootstrap.language
							},
							{
								name:  "BOOTSTRAP_PERMALINK_STRUCTURE"
								value: #config.bootstrap.permalinkStructure
							},
							{
								name:  "WORDPRESS_MULTISITE_ENABLED"
								value: "\(#config.wordpress.multisite.enabled)"
							},
							{
								name:  "WORDPRESS_MULTISITE_MODE"
								value: #config.wordpress.multisite.mode
							},
							{
								name: "BOOTSTRAP_ADMIN_PASSWORD"
								valueFrom: secretKeyRef: {
									name: #config.#adminSecretName
									key:  #config.#adminSecretKey
								}
							},
							{
								name:  "WORDPRESS_DB_HOST"
								value: "\(#config.#databaseHost):\(#config.#databasePort)"
							},
							{
								name:  "WORDPRESS_DB_NAME"
								value: #config.#databaseName
							},
							{
								name:  "WORDPRESS_DB_USER"
								value: #config.#databaseUsername
							},
							{
								name: "WORDPRESS_DB_PASSWORD"
								valueFrom: secretKeyRef: {
									name: #config.#databaseSecretName
									key:  #config.#databaseSecretKey
								}
							},
						]
						if #config.bootstrap.resources != _|_ {
							resources: #config.bootstrap.resources
						}
						volumeMounts: [
							{
								name:      "wordpress-data"
								mountPath: "/var/www/html"
							},
						]
					},
				]
				volumes: [
					{
						name: "wordpress-data"
						persistentVolumeClaim: claimName: #config.#pvcClaimName
					},
				]
			}
		}
	}
}
