@extern(embed)

package templates

import (
	"regexp"
	"strings"
	"text/template"

	corev1 "k8s.io/api/core/v1"
)

_configureGpgEnvironmentSh: string @embed(file="configure_gpg_environment.sh", type=text)
_configureSshSigningSh:     string @embed(file="configure_ssh_signing.sh", type=text)
_initDirectoryStructureTpl: string @embed(file="init_directory_structure.sh.tpl", type=text)
_configureGiteaTpl:         string @embed(file="configure_gitea.sh.tpl", type=text)

#InitSecret: corev1.#Secret & {
	#config: #Config

	apiVersion: "v1"
	kind:       "Secret"
	metadata: {
		name:      "\(#config.metadata.name)-init"
		namespace: #config.metadata.namespace
		labels:    #config.metadata.labels
	}
	type: "Opaque"
	stringData: {
		"configure_gpg_environment.sh": _configureGpgEnvironmentSh
		"configure_ssh_signing.sh":     _configureSshSigningSh
		"init_directory_structure.sh": template.Execute(_initDirectoryStructureTpl, {
			initPreScript: #config.initPreScript
			rootless:      #config.image.rootless
			gpgSigning:    #config.signing.enabled && (#config.signing.privateKey != "" || #config.signing.existingSecret != "")
			sshSigning:    #config.signing.enabled && (#config.signing.ssh.privateKey != "" || #config.signing.ssh.existingSecret != "")
		})
		"configure_gitea.sh": template.Execute(_configureGiteaTpl, {
			hasAdmin:   #config.gitea.admin.existingSecret != "" || #config.gitea.admin.username != ""
			adminEmail: #config.gitea.admin.email
			ldap: [
				for idx, val in #config.gitea.ldap {
					name: val.name
					args: strings.Join([
						if val.bindDn == _|_ {"--bind-dn \"${GITEA_LDAP_BIND_DN_\(idx)}\""},
						if val.bindPassword == _|_ {"--bind-password \"${GITEA_LDAP_PASSWORD_\(idx)}\""},
						for k, v in val if k != "enabled" && k != "existingSecret" {
							let _flag = strings.ToLower(regexp.ReplaceAll("([a-z0-9])([A-Z])", k, "${1}-${2}"))
							if k == "bindDn" {"--\(_flag) \"${GITEA_LDAP_BIND_DN_\(idx)}\""}
							if k == "bindPassword" {"--\(_flag) \"${GITEA_LDAP_PASSWORD_\(idx)}\""}
							if k == "port" {"--port \(v)"}
							if k == "notActive" || k == "skipTlsVerify" || k == "allowDeactivateAll" || k == "synchronizeUsers" || k == "attributesInBind" {"--\(_flag)"}
							if k != "bindDn" && k != "bindPassword" && k != "port" && k != "notActive" && k != "skipTlsVerify" && k != "allowDeactivateAll" && k != "synchronizeUsers" && k != "attributesInBind" {"--\(_flag) '\(v)'"}
						},
					], " ")
				},
			]
			oauth: [
				for idx, val in #config.gitea.oauth {
					name: val.name
					args: strings.Join([
						if val.key == _|_ {"--key \"${GITEA_OAUTH_KEY_\(idx)}\""},
						if val.secret == _|_ {"--secret \"${GITEA_OAUTH_SECRET_\(idx)}\""},
						for k, v in val if k != "existingSecret" {
							let _flag = strings.ToLower(regexp.ReplaceAll("([a-z0-9])([A-Z])", k, "${1}-${2}"))
							if k == "skipLocal-2fa" || k == "groupTeamMapRemoval" || k == "skip-local-2fa" || k == "group-team-map-removal" || k == "dyn-group-maps-removal" || k == "dynGroupMapsRemoval" {"--\(_flag)"}
							if k == "dyn-group-maps" || k == "dynGroupMaps" || k == "group-team-map" || k == "groupTeamMap" {"--\(_flag) '\(v)'"}
							if k != "skipLocal-2fa" && k != "groupTeamMapRemoval" && k != "skip-local-2fa" && k != "group-team-map-removal" && k != "dyn-group-maps-removal" && k != "dynGroupMapsRemoval" && k != "dyn-group-maps" && k != "dynGroupMaps" && k != "group-team-map" && k != "groupTeamMap" {"--\(_flag) \"\(v)\""}
						},
					], " ")
				},
			]
		})
	}
}
