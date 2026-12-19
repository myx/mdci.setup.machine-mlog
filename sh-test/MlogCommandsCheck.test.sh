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

for commandName in mlog-daemon-status mlog-daemon-restart ; do
	commandFile="$packageRoot/data/os-commands/$commandName"
	check "$commandName is shipped" "[ -x '$commandFile' ]"
	check "$commandName parses" "sh -n '$commandFile'"
done

check "daemon status checks the VictoriaLogs service" 'grep -q "MLOG_SERVICE_NAME" "$packageRoot/data/os-commands/mlog-daemon-status"'
check "daemon status checks nginx and oauth" 'grep -q "nginx" "$packageRoot/data/os-commands/mlog-daemon-status" && grep -q "oauth2_proxy" "$packageRoot/data/os-commands/mlog-daemon-status"'
check "daemon restart restarts the server stack" 'grep -q "nginx oauth2_proxy" "$packageRoot/data/os-commands/mlog-daemon-restart"'

for rigName in MlogCheckClients MlogCheckServers MlogUpdateClients MlogUpdateServers ; do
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

echo "$failCount failed"
[ "$failCount" = 0 ]
