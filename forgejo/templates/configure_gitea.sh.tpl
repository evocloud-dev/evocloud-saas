#!/usr/bin/env bash

set -euo pipefail

echo '==== BEGIN GITEA CONFIGURATION ===='

{ # try
  gitea migrate
} || { # catch
  echo "Forgejo migrate might fail due to database connection...This init-container will try again in a few seconds"
  exit 1
}
{{- if .hasAdmin }}

function configure_admin_user() {
  local full_admin_list=$(gitea admin user list --admin)
  local actual_user_table=''

  local regex="(.*)(ID\s+Username\s+Email\s+IsActive.*)"
  if [[ "${full_admin_list}" =~ $regex ]]; then
    actual_user_table=$(echo "${BASH_REMATCH[2]}" | tail -n+2)
  else
    echo "ERROR: 'configure_admin_user' was not able to determine the current list of admin users."
    echo "DEBUG: Output of 'gitea admin user list --admin'"
    echo "--"
    echo "${full_admin_list}"
    echo "--"
    exit 1
  fi

  local ACCOUNT_ID=$(echo "${actual_user_table}" | grep -E "\s+${GITEA_ADMIN_USERNAME}\s+" | awk -F " " "{printf \$1}")
  if [[ -z "${ACCOUNT_ID}" ]]; then
    local -a create_args
    create_args=(--admin --username "${GITEA_ADMIN_USERNAME}" --password "${GITEA_ADMIN_PASSWORD}" --email "{{ .adminEmail }}")
    if [[ "${GITEA_ADMIN_PASSWORD_MODE}" = initialOnlyRequireReset ]]; then
      create_args+=(--must-change-password=true)
    else
      create_args+=(--must-change-password=false)
    fi
    echo "No admin user '${GITEA_ADMIN_USERNAME}' found. Creating now..."
    gitea admin user create "${create_args[@]}"
    echo '...created.'
  else
    if [[ "${GITEA_ADMIN_PASSWORD_MODE}" = keepUpdated ]]; then
      echo "Admin account '${GITEA_ADMIN_USERNAME}' already exist. Running update to sync password..."
      local -a change_args
      change_args=(--username "${GITEA_ADMIN_USERNAME}" --password "${GITEA_ADMIN_PASSWORD}" --must-change-password=false)
      gitea admin user change-password "${change_args[@]}"
      echo '...password sync done.'
    else
      echo "Admin account '${GITEA_ADMIN_USERNAME}' already exist, but update mode is set to '${GITEA_ADMIN_PASSWORD_MODE}'. Skipping."
    fi
  fi
}

configure_admin_user
{{- end }}

function configure_ldap() {
{{- if .ldap }}
{{- range .ldap }}
  local LDAP_NAME='{{ .name }}'
  local full_auth_list=$(gitea admin auth list --vertical-bars)
  local actual_auth_table=''

  local regex="(.*)(ID\s+\|Name\s+\|Type\s+\|Enabled.*)"
  if [[ "${full_auth_list}" =~ $regex ]]; then
    actual_auth_table=$(echo "${BASH_REMATCH[2]}" | tail -n+2)
  else
    echo "ERROR: 'configure_ldap' was not able to determine the current list of authentication sources."
    echo "${full_auth_list}"
    exit 1
  fi

  local GITEA_AUTH_ID=$(echo "${actual_auth_table}" | grep -E "\|${LDAP_NAME}\s+\|" | grep -iE '\|LDAP \(via BindDN\)\s+\|' | awk -F " " "{print \$1}")

  if [[ -z "${GITEA_AUTH_ID}" ]]; then
    echo "No ldap configuration found with name '${LDAP_NAME}'. Installing it now..."
    gitea admin auth add-ldap {{ .args }}
    echo '...installed.'
  else
    echo "Existing ldap configuration with name '${LDAP_NAME}': '${GITEA_AUTH_ID}'. Running update to sync settings..."
    gitea admin auth update-ldap --id "${GITEA_AUTH_ID}" {{ .args }}
    echo '...sync settings done.'
  fi
{{- end }}
{{- else }}
  echo 'no ldap configuration... skipping.'
{{- end }}
}

configure_ldap

function configure_oauth() {
{{- if .oauth }}
{{- range .oauth }}
  local OAUTH_NAME='{{ .name }}'
  local full_auth_list=$(gitea admin auth list --vertical-bars)
  local actual_auth_table=''

  local regex="(.*)(ID\s+\|Name\s+\|Type\s+\|Enabled.*)"
  if [[ "${full_auth_list}" =~ $regex ]]; then
    actual_auth_table=$(echo "${BASH_REMATCH[2]}" | tail -n+2)
  else
    echo "ERROR: 'configure_oauth' was not able to determine the current list of authentication sources."
    echo "${full_auth_list}"
    exit 1
  fi

  local AUTH_ID=$(echo "${actual_auth_table}" | grep -E "\|${OAUTH_NAME}\s+\|" | grep -iE '\|OAuth2\s+\|' | awk -F " " "{print \$1}")

  if [[ -z "${AUTH_ID}" ]]; then
    echo "No oauth configuration found with name '${OAUTH_NAME}'. Installing it now..."
    gitea admin auth add-oauth {{ .args }}
    echo '...installed.'
  else
    echo "Existing oauth configuration with name '${OAUTH_NAME}': '${AUTH_ID}'. Running update to sync settings..."
    gitea admin auth update-oauth --id "${AUTH_ID}" {{ .args }}
    echo '...sync settings done.'
  fi
{{- end }}
{{- else }}
  echo 'no oauth configuration... skipping.'
{{- end }}
}

configure_oauth

echo '==== END GITEA CONFIGURATION ===='
