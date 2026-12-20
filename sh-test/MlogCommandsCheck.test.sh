#!/usr/bin/env bash
#
# MLOG server instance commands act on the local daemon. The rig commands are
# central CDCI checks and filtered mass deploys.

set -u

packageRoot="$( cd "$( dirname "$0" )/.." && pwd )"
failCount=0

check() {
	if eval "$2" ; then
		echo "ok   $1"
	else
		echo "FAIL $1"
		failCount=$(( failCount + 1 ))
	fi
}

for commandName in mlog-daemon-status mlog-daemon-restart mlog-query ; do
	commandFile="$packageRoot/data/os-commands/$commandName"
	check "$commandName is shipped" "[ -x '$commandFile' ]"
	check "$commandName parses" "sh -n '$commandFile'"
done

check "daemon status checks the VictoriaLogs service" 'grep -q "MLOG_SERVICE_NAME" "$packageRoot/data/os-commands/mlog-daemon-status"'
check "daemon status checks nginx and oauth" 'grep -q "nginx" "$packageRoot/data/os-commands/mlog-daemon-status" && grep -q "oauth2_proxy" "$packageRoot/data/os-commands/mlog-daemon-status"'
check "daemon restart restarts the server stack" 'grep -q "nginx oauth2_proxy" "$packageRoot/data/os-commands/mlog-daemon-restart"'
check "query reads the local VictoriaLogs API" 'grep -q "/select/logsql/query" "$packageRoot/data/os-commands/mlog-query"'
check "query has a live tail mode" 'grep -q "/select/logsql/tail" "$packageRoot/data/os-commands/mlog-query" && grep -q -- "--follow" "$packageRoot/data/os-commands/mlog-query"'

for rigName in MlogCheckClients MlogCheckServers MlogUpdateClients MlogUpdateServers MlogsGrep MlogsWatch MlogUpdate ; do
	rigFile="$packageRoot/sh-scripts/$rigName.fn.sh"
	check "$rigName rig command is shipped" "[ -x '$rigFile' ]"
	check "$rigName rig command parses" "bash -n '$rigFile'"
	check "$rigName defines its own function" "grep -q '^${rigName}()' '$rigFile'"
	check "$rigName help include is shipped" "[ -f '$packageRoot/sh-lib/help/Help.${rigName}.include' ]"
	check "$rigName help manual is shipped" "[ -f '$packageRoot/sh-lib/help/Help.${rigName}.help.md' ]"
done

check "client check uses ExecuteParallel" 'grep -q "ExecuteParallel" "$packageRoot/sh-scripts/MlogCheckClients.fn.sh"'
check "client check defaults to the logger role" 'grep -q "select-merged-provides standard/setup.feature-mlog-logger" "$packageRoot/sh-scripts/MlogCheckClients.fn.sh"'
check "client check runs the client status command" 'grep -q "/usr/local/sbin/mlog-client-status" "$packageRoot/sh-scripts/MlogCheckClients.fn.sh"'
check "server check defaults to the server role" 'grep -q "select-merged-provides standard/setup.machine-mlog" "$packageRoot/sh-scripts/MlogCheckServers.fn.sh"'
check "server check runs the daemon status command" 'grep -q "/usr/local/sbin/mlog-daemon-status" "$packageRoot/sh-scripts/MlogCheckServers.fn.sh"'
check "client update uses the deploy tool" 'grep -q "DeployProjectSsh" "$packageRoot/sh-scripts/MlogUpdateClients.fn.sh"'
check "client update deploys full" 'grep -q "prepare-full --deploy-full" "$packageRoot/sh-scripts/MlogUpdateClients.fn.sh"'
check "server update uses the deploy tool" 'grep -q "DeployProjectSsh" "$packageRoot/sh-scripts/MlogUpdateServers.fn.sh"'
check "server update deploys full" 'grep -q "prepare-full --deploy-full" "$packageRoot/sh-scripts/MlogUpdateServers.fn.sh"'
check "logs grep defaults to one hour" 'grep -q "last=.1h" "$packageRoot/sh-scripts/MlogsGrep.fn.sh"'
check "logs grep reads the client VLOGS_HOST" 'grep -q "VLOGS_HOST" "$packageRoot/sh-scripts/MlogsGrep.fn.sh"'
check "logs grep derives servers from clients" 'grep -q "setup.instance-\${vlogsHost}" "$packageRoot/sh-scripts/MlogsGrep.fn.sh"'
check "logs grep runs the server query command" 'grep -q "/usr/local/sbin/mlog-query" "$packageRoot/sh-scripts/MlogsGrep.fn.sh"'
check "logs grep uses the central fleet executor" 'grep -q "ExecuteParallel" "$packageRoot/sh-scripts/MlogsGrep.fn.sh"'
check "logs watch is a grep alias with last 0" 'grep -q "MlogsGrep" "$packageRoot/sh-scripts/MlogsWatch.fn.sh" && grep -q -- "--last 0" "$packageRoot/sh-scripts/MlogsWatch.fn.sh"'
check "logs watch defaults follow" 'grep -q -- "--follow" "$packageRoot/sh-scripts/MlogsWatch.fn.sh"'
check "update macro deploys full" 'grep -q "prepare-full --deploy-full" "$packageRoot/sh-scripts/MlogUpdate.fn.sh"'

echo "$failCount failed"
[ "$failCount" = 0 ]
