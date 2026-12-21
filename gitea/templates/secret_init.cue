// SPDX-License-Identifier: Apache-2.0

package templates

import (
	"strings"

	corev1 "k8s.io/api/core/v1"
)

#InitSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.#fullname)-init"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
		if len(#config.#commonAnnotations) > 0 {
			annotations: #config.#commonAnnotations
		}
	}
	type: "Opaque"
	stringData: {
		"configure_gitea.sh": strings.Join([
			"""
				#!/usr/bin/env bash
				set -euo pipefail

				echo '==== BEGIN GITEA AUTH CONFIGURATION ===='
				mkdir -p "$(dirname "${GITEA_APP_INI}")"
				if [ ! -f "${GITEA_APP_INI}" ]; then
				  touch "${GITEA_APP_INI}"
				fi
				gitea migrate --config "${GITEA_APP_INI}"
				""",
			for idx, v in #config.gitea.ldap {
				let _args = strings.Join([
					"--name '\(v.name)'",
					"--security-protocol '\(v.securityProtocol)'",
					"--host '\(v.host)'",
					"--port \(v.port)",
					"--user-search-base '\(v.userSearchBase)'",
					"--user-filter '\(v.userFilter)'",
					"--email-attribute '\(v.emailAttribute)'",
					"--bind-dn \"${GITEA_LDAP_BIND_DN_\(idx)}\"",
					"--bind-password \"${GITEA_LDAP_PASSWORD_\(idx)}\"",
					if v.adminFilter != _|_ {
						"--admin-filter '\(v.adminFilter)'"
					},
					if v.usernameAttribute != _|_ {
						"--username-attribute '\(v.usernameAttribute)'"
					},
					if v.publicSSHKeyAttribute != _|_ {
						"--public-ssh-key-attribute '\(v.publicSSHKeyAttribute)'"
					},
					if v.notActive {
						"--not-active"
					},
					if v.skipTlsVerify {
						"--skip-tls-verify"
					},
					if v.allowDeactivateAll {
						"--allow-deactivate-all"
					},
					if v.synchronizeUsers {
						"--synchronize-users"
					},
					if v.attributesInBind {
						"--attributes-in-bind"
					},
				], " ")
				"""
				LDAP_NAME='\(v.name)'
				full_auth_list=$(gitea admin auth list --config "${GITEA_APP_INI}" --vertical-bars)
				GITEA_AUTH_ID=$(echo "${full_auth_list}" | grep -E "\\|${LDAP_NAME}[[:space:]]+\\|" | grep -iE '\\|LDAP \\(via BindDN\\)[[:space:]]+\\|' | awk -F " " '{print $1}' || true)
				if [[ -z "${GITEA_AUTH_ID}" ]]; then
				  echo "No ldap configuration found with name '${LDAP_NAME}'. Installing it now..."
				  gitea admin auth add-ldap --config "${GITEA_APP_INI}" \(_args)
				else
				  echo "Existing ldap configuration with name '${LDAP_NAME}': '${GITEA_AUTH_ID}'. Updating..."
				  gitea admin auth update-ldap --config "${GITEA_APP_INI}" --id "${GITEA_AUTH_ID}" \(_args)
				fi
				"""
			},
			for idx, v in #config.gitea.oauth {
				let _keyArg = [
					if v.existingSecret != "" {
						"--key \"${GITEA_OAUTH_KEY_\(idx)}\""
					},
					if v.existingSecret == "" {
						if v.key != _|_ {
							"--key \"\(v.key)\""
						}
					},
				]
				let _secretArg = [
					if v.existingSecret != "" {
						"--secret \"${GITEA_OAUTH_SECRET_\(idx)}\""
					},
					if v.existingSecret == "" {
						if v.secret != _|_ {
							"--secret \"\(v.secret)\""
						}
					},
				]
				let _args = strings.Join([
					"--name \"\(v.name)\"",
					"--provider \"\(v.provider)\"",
					for a in _keyArg {a},
					for a in _secretArg {a},
					if v.autoDiscoverUrl != _|_ {
						"--auto-discover-url \"\(v.autoDiscoverUrl)\""
					},
					if v.useCustomUrls != _|_ {
						"--use-custom-urls \"\(v.useCustomUrls)\""
					},
					if v.customAuthUrl != _|_ {
						"--custom-auth-url \"\(v.customAuthUrl)\""
					},
					if v.customTokenUrl != _|_ {
						"--custom-token-url \"\(v.customTokenUrl)\""
					},
					if v.customProfileUrl != _|_ {
						"--custom-profile-url \"\(v.customProfileUrl)\""
					},
					if v.customEmailUrl != _|_ {
						"--custom-email-url \"\(v.customEmailUrl)\""
					},
					if v.iconUrl != _|_ {
						"--icon-url \"\(v.iconUrl)\""
					},
					if v.scopes != _|_ {
						"--scopes \"\(v.scopes)\""
					},
					if v.groupClaimName != _|_ {
						"--group-claim-name \"\(v.groupClaimName)\""
					},
					if v.adminGroup != _|_ {
						"--admin-group \"\(v.adminGroup)\""
					},
					if v.restrictedGroup != _|_ {
						"--restricted-group \"\(v.restrictedGroup)\""
					},
					if v.groupTeamMap != _|_ {
						"--group-team-map \"\(v.groupTeamMap)\""
					},
					if v.skipLocalTwoFa != _|_ {
						"--skip-local-2fa \"\(v.skipLocalTwoFa)\""
					},
				], " ")
				"""
				OAUTH_NAME='\(v.name)'
				full_auth_list=$(gitea admin auth list --config "${GITEA_APP_INI}" --vertical-bars)
				AUTH_ID=$(echo "${full_auth_list}" | grep -E "\\|${OAUTH_NAME}[[:space:]]+\\|" | grep -iE '\\|OAuth2[[:space:]]+\\|' | awk -F " " '{print $1}' || true)
				if [[ -z "${AUTH_ID}" ]]; then
				  echo "No oauth configuration found with name '${OAUTH_NAME}'. Installing it now..."
				  gitea admin auth add-oauth --config "${GITEA_APP_INI}" \(_args)
				else
				  echo "Existing oauth configuration with name '${OAUTH_NAME}': '${AUTH_ID}'. Updating..."
				  gitea admin auth update-oauth --config "${GITEA_APP_INI}" --id "${AUTH_ID}" \(_args)
				fi
				"""
			},
			"echo '==== END GITEA AUTH CONFIGURATION ===='",
		], "\n")
	}
}
