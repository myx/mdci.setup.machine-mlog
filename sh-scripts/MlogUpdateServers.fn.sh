#!/usr/bin/env bash

if [ -z "$MMDAPP" ] ; then
	set -e
	export MMDAPP="$( cd "$( dirname "$0" )/../../../../.." && pwd )"
	echo "$0: Working in: $MMDAPP" >&2
	[ -d "$MMDAPP/.local" ] || ( echo "⛔ ERROR: expecting '.local' directory." >&2 && exit 1 )
fi

MlogUpdateServers(){

	local MDSC_CMD='MlogUpdateServers'
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $(printf '%q ' "$@")" >&2

	set -e

	case "$1" in
		''|--help|--help-syntax)
			echo "📘 syntax: MlogUpdateServers.fn.sh <project-selector> [<ssh arguments>...]" >&2
			echo "📘 rolls server settings and targets by a full deploy; change the instance projects first" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.MlogUpdateServers.include"
			fi
			set +e ; return 1
		;;
	esac

	type DeployProjectSsh > /dev/null 2>&1 || {
		echo "⛔ ERROR: DeployProjectSsh is not loaded; run from the Deploy console." >&2
		set +e ; return 1
	}

	DeployProjectSsh "$@" --prepare-full --deploy-full
}

case "$0" in
	*/sh-scripts/MlogUpdateServers.fn.sh)
		MlogUpdateServers "$@"
	;;
esac
