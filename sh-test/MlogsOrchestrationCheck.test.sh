#!/usr/bin/env bash
#
# MlogsGrep selects clients, resolves their VLOGS_HOST, derives the server set
# and asks that server for the host-scoped query. MlogsWatch is its follow
# default. The tool calls are stubbed so the test runs without a fleet.

set -u

packageRoot="$( cd "$( dirname "$0" )/.." && pwd )"
workspaceRoot="$( cd "$packageRoot/../../../.." && pwd )"
workDir="$( mktemp -d "$packageRoot/.test.XXXXXX" )" || exit 1
trap 'rm -rf -- "$workDir"' EXIT
failCount=0

check() {
	if eval "$2" ; then
		echo "ok   $1"
	else
		echo "FAIL $1"
		failCount=$(( failCount + 1 ))
	fi
}

export MMDAPP="$workspaceRoot"
MDSC_DETAIL=''
export MDSC_DETAIL
Require() { :; }
DeployProjectSsh() {
	case "$*" in
		*setup.instance-client1.example.org*) printf 'VLOGS_HOST=srv.example.org\n' ;;
		*setup.instance-client2.example.org*) printf 'VLOGS_HOST=srv.example.org\n' ;;
		*) : ;;
	esac
}
ListDistroProjects() {
	case "$*" in
		*"--one-project setup.instance-srv.example.org"*) printf 'dev/mdci-instances-dev/setup.instance-srv.example.org\n' ;;
		*) : ;;
	esac
}
ExecuteParallel() {
	printf '%s\n' "$MDSC_SELECT_PROJECTS" > "$workDir/server-projects"
	printf '%s\n' "$*" > "$workDir/execute-args"
}

. "$packageRoot/sh-scripts/MlogsGrep.fn.sh"

MDSC_SELECT_PROJECTS='dev/mdci-instances-dev/setup.instance-client1.example.org dev/mdci-instances-dev/setup.instance-client2.example.org'
export MDSC_SELECT_PROJECTS

MlogsGrep --select-from-env > "$workDir/out" 2> "$workDir/err" || true

check "the server project is derived once from both clients" 'grep -qx "dev/mdci-instances-dev/setup.instance-srv.example.org" "$workDir/server-projects"'
check "the query scopes both client hosts" 'grep -q "client1" "$workDir/execute-args" && grep -q "client2" "$workDir/execute-args" && grep -q "host:" "$workDir/execute-args"'
check "the query keeps the default one-hour window" 'grep -q -- "--last 1h" "$workDir/execute-args"'
check "the query does not follow by default" '! grep -q -- "--follow" "$workDir/execute-args"'
check "the original selection is restored" '[ "$MDSC_SELECT_PROJECTS" = "dev/mdci-instances-dev/setup.instance-client1.example.org dev/mdci-instances-dev/setup.instance-client2.example.org" ]'

(
	MlogsGrep() {
		printf '%s\n' "$*" > "$workDir/watch-args"
	}
	. "$packageRoot/sh-scripts/MlogsWatch.fn.sh"
	MlogsWatch --last 1h
)
check "watch passes an explicit history window" 'grep -q -- "--last 1h" "$workDir/watch-args"'
check "watch adds follow" 'grep -q -- "--follow" "$workDir/watch-args"'

(
	MlogsGrep() {
		printf '%s\n' "$*" > "$workDir/watch-default-args"
	}
	. "$packageRoot/sh-scripts/MlogsWatch.fn.sh"
	MlogsWatch
)
check "watch defaults to now" 'grep -q -- "--last 0" "$workDir/watch-default-args"'
check "watch defaults to follow" 'grep -q -- "--follow" "$workDir/watch-default-args"'

echo "$failCount failed"
[ "$failCount" = 0 ]
