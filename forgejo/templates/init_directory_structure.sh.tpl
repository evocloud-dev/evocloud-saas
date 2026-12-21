#!/usr/bin/env bash

set -euo pipefail
{{- if .initPreScript }}

# BEGIN: initPreScript
{{ .initPreScript }}
# END: initPreScript
{{- end }}

set -x
{{- if not .rootless }}
chown 1000:1000 /data
{{- end }}
mkdir -p /data/git/.ssh
chmod -R 700 /data/git/.ssh
[ ! -d /data/gitea/conf ] && mkdir -p /data/gitea/conf

# prepare temp directory structure
mkdir -p "${GITEA_TEMP}"
{{- if not .rootless }}
chown 1000:1000 "${GITEA_TEMP}"
{{- end }}
chmod ug+rwx "${GITEA_TEMP}"
{{- if .gpgSigning }}

if [ ! -d "${GNUPGHOME}" ]; then
  mkdir -p "${GNUPGHOME}"
  chmod 700 "${GNUPGHOME}"
  chown 1000:1000 "${GNUPGHOME}"
fi
{{- end }}
{{- if .sshSigning }}
install -d -m 700 -o 1000 -g 1000 /data/git/.ssh-signing
{{- end }}
