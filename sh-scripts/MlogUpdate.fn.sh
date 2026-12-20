#!/usr/bin/env bash

if [ -z "$MMDAPP" ] ; then
	set -e
	export MMDAPP="$( cd "$( dirname "$0" )/../../../../.." && pwd )"
	echo "$0: Working in: $MMDAPP" >&2
	[ -d "$MMDAPP/.local" ] || ( echo "⛔ ERROR: expecting '.local' directory." >&2 && exit 1 )
fi

MlogUpdate(){

	local MDSC_CMD='MlogUpdate'
	[ -z "$MDSC_DETAIL" ] || echo "> $MDSC_CMD $(printf '%q ' "$@")" >&2

	set -e

	case "${1:-}" in
		--help|--help-syntax)
			echo "📘 syntax: MlogUpdate.fn.sh <project-selector>" >&2
			echo "📘 full deploy of the selected MLOG client or server instances" >&2
			if [ "$1" = "--help" ] ; then
				. "$( cd "$( dirname "${BASH_SOURCE[0]}" )/../sh-lib/help" && pwd )/Help.MlogUpdate.include"
			fi
			return 0
		;;
		--select-from-env)
			shift
		;;
		--*)
			Require ListDistroProjects
			ListDistroProjects --select-execute-default MlogUpdate "$@"
			return 0
		;;
		'')
			echo "📘 syntax: MlogUpdate.fn.sh <project-selector>" >&2
			set +e ; return 1
		;;
		*)
			echo "⛔ ERROR: MlogUpdate expects a project selector." >&2
			set +e ; return 1
		;;
	esac

	if [ -z "${MDSC_SELECT_PROJECTS:-}" ] ; then
		echo "⛔ ERROR: MlogUpdate has no selected projects." >&2
		set +e ; return 1
	fi

	Require DeployProjectSsh
	DeployProjectSsh --select-from-env --prepare-full --deploy-full
}

case "$0" in
	*/sh-scripts/MlogUpdate.fn.sh)
		MlogUpdate "$@"
	;;
esac
