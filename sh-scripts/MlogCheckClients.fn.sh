#!/usr/bin/env bash

if [ -z "$MMDAPP" ] ; then
	set -e
	export MMDAPP="$( cd "$( dirname "$0" )/../../../../.." && pwd )"
	echo "$0: Working in: $MMDAPP" >&2
	[ -d "$MMDAPP/.local" ] || ( echo "⛔ ERROR: expecting '.local' directory." >&2 && exit 1 )
fi

MlogCheckClients(){

	local MDSC_CMD='MlogCheckClients'
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $(printf '%q ' "$@")" >&2

	set -e

	case "$1" in
		--help|--help-syntax)
			echo "📘 syntax: MlogCheckClients.fn.sh [<project-selector>] [<ssh arguments>...]" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.MlogCheckClients.include"
			fi
			return 0
		;;
	esac

	type ExecuteParallel > /dev/null 2>&1 || {
		echo "⛔ ERROR: ExecuteParallel is not loaded; run from the Deploy console." >&2
		set +e ; return 1
	}

	if [ $# -eq 0 ] ; then
		ExecuteParallel --select-merged-provides standard/setup.feature-mlog-logger --execute-command '/usr/local/sbin/mlog-client-status'
	else
		ExecuteParallel "$@" --execute-command '/usr/local/sbin/mlog-client-status'
	fi
}

case "$0" in
	*/sh-scripts/MlogCheckClients.fn.sh)
		MlogCheckClients "$@"
	;;
esac
