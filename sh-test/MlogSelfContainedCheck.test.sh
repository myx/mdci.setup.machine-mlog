#!/usr/bin/env bash
#
# setup.machine-mlog carries its own FreeBSD tuning pass, nginx front with the
# htpasswd gate, and the fluent-bit parsers its inputs name. It requires only
# the base packages, and no other package provides those parts for it.

set -u

packageRoot="$( cd "$( dirname "$0" )/.." && pwd )"
projectFile="$packageRoot/project.inf"
failCount=0

check() {
	if eval "$2" ; then
		echo "ok   $1"
	else
		echo "FAIL $1"
		failCount=$(( failCount + 1 ))
	fi
}

check "requires the FreeBSD floor" 'grep -q "^[[:space:]]*standard/setup.machine-freebsd" "$projectFile"'
check "requires the myx.common feature" 'grep -q "^[[:space:]]*standard/setup.feature-myx.common" "$projectFile"'
check "requires no victoria-services package" '! grep -q "victoria-services" "$projectFile"'
check "tuning fragment exists" '[ -f "$packageRoot/host/install/common-mlog.0.freebsd.txt" ]'
check "nginx fragment exists" '[ -f "$packageRoot/host/install/common-mlog.2.nginx.txt" ]'
check "parsers file exists" '[ -f "$packageRoot/data/fluent-bit-parsers/victoria-parsers.yaml" ]'
check "nginx package is inserted" 'grep -q "OS_PACKAGES:insert:nginx" "$projectFile"'
check "pkg latest repo is defined" 'grep -q "FREEBSD_PKG_LATEST:define:YES" "$projectFile"'

tuningLine="$( grep -n 'common-mlog.0.freebsd.txt' "$projectFile" | head -1 | cut -d: -f1 )"
nginxLine="$( grep -n 'common-mlog.2.nginx.txt' "$projectFile" | head -1 | cut -d: -f1 )"
setupLine="$( grep -n 'common-mlog-setup.txt' "$projectFile" | head -1 | cut -d: -f1 )"
check "fragments run in order: tuning, nginx, setup" '[ -n "$tuningLine" ] && [ -n "$nginxLine" ] && [ -n "$setupLine" ] && [ "$tuningLine" -lt "$nginxLine" ] && [ "$nginxLine" -lt "$setupLine" ]'

setupFile="$packageRoot/host/install/common-mlog-setup.txt"
challengeCount="$( grep -c 'WWW-Authenticate' "$setupFile" || : )"
emptyGateCount="$( grep -c 'if (\\$remote_user = "")' "$setupFile" || : )"
check "both locations challenge an empty user with 401" '[ "$challengeCount" = 2 ] && [ "$emptyGateCount" = 2 ]'

firstEmptyLine="$( grep -n 'if (\\$remote_user = "")' "$setupFile" | head -1 | cut -d: -f1 )"
firstPatternLine="$( grep -n 'if (\\$remote_user !~\*' "$setupFile" | head -1 | cut -d: -f1 )"
check "the empty-user challenge comes before the pattern gate" '[ -n "$firstEmptyLine" ] && [ -n "$firstPatternLine" ] && [ "$firstEmptyLine" -lt "$firstPatternLine" ]'

check "oauth2-proxy package is inserted" 'grep -q "OS_PACKAGES:insert:oauth2-proxy" "$projectFile"'
check "google provider is configured" 'grep -q "provider = \"google\"" "$setupFile"'
check "browsers go through auth_request" 'grep -q "auth_request /oauth2/auth" "$setupFile"'
check "sign-in is enabled only when a client id is set" 'grep -q "MLOG_OAUTH_CLIENT_ID" "$setupFile" && grep -q "MLOG_OAUTH_ENABLED" "$setupFile"'
check "client secret is a variable reference, never a literal" 'grep -q "client_secret = \"\${MLOG_OAUTH_CLIENT_SECRET}\"" "$setupFile"'
check "cookie secret is a variable reference, never a literal" 'grep -q "cookie_secret = \"\${MLOG_OAUTH_COOKIE_SECRET}\"" "$setupFile"'
check "missing oauth secrets stop the install" 'grep -q "MLOG_OAUTH_CLIENT_SECRET and MLOG_OAUTH_COOKIE_SECRET must be set" "$setupFile"'
check "shipped logs keep the basic auth insert gate" 'grep -q "location /insert/" "$setupFile" && grep -q "MLOG_AUTH_INSERT" "$setupFile"'
check "the oauth service is enabled and restarted" 'grep -q "oauth2_proxy_enable=YES" "$setupFile" && grep -q "service oauth2_proxy restart" "$setupFile"'
check "the config file is private" 'grep -q "chmod 600 /usr/local/etc/oauth2-proxy.cfg" "$setupFile"'
check "the fragment parses under sh" 'sh -n "$setupFile"'

echo "$failCount failed"
[ "$failCount" = 0 ]
